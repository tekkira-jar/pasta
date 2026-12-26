// HUDHelper.mm
// MoggVPN

#import <Foundation/Foundation.h>
#import <errno.h>
#import <spawn.h>
#import <signal.h>
#import <stdio.h>
#import <string.h>
#import <unistd.h>
#import <libproc.h>
#import <mach-o/dyld.h>
#import <notify.h>

#import "HUDHelper.h"
#import "MoggBridge.h"

extern "C" char **environ;

#ifndef PROC_ALL_PIDS
#define PROC_ALL_PIDS 1
#endif

#define MV_PERSONA_FLAGS 1
extern "C" int posix_spawnattr_set_persona_np(const posix_spawnattr_t * __restrict, uid_t, uint32_t);
extern "C" int posix_spawnattr_set_persona_uid_np(const posix_spawnattr_t * __restrict, uid_t);
extern "C" int posix_spawnattr_set_persona_gid_np(const posix_spawnattr_t * __restrict, uid_t);

static const char *const kMVWorkerArgument = "--w";
static pid_t sMVWorkerPid = 0;
static volatile bool sHudReady = false;
static int sHudReadyToken = 0;
// Последняя попытка спавна воркера — для диагностики на экране приложения.
static int sMVSpawnError = 0;
static int sMVSpawnStage = -1;
static pid_t sMVSpawnPid = 0;
static volatile int sMVWorkerStage = -1;
static int sMVWorkerStageToken = 0;

static const char *MVExecutablePath(void)
{
    static char path[4096] = {0};
    if (path[0] != 0) return path;

    uint32_t size = sizeof(path);
    if (_NSGetExecutablePath(path, &size) == 0 && path[0] != 0) {
        return path;
    }

    path[0] = 0;
    NSString *bundlePath = [NSBundle mainBundle].executablePath;
    if (bundlePath.length > 0) {
        strlcpy(path, bundlePath.fileSystemRepresentation, sizeof(path));
    }
    return path;
}

static NSString *MVResolvedExecutablePath(void)
{
    static NSString *resolved = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        const char *path = MVExecutablePath();
        if (path && path[0]) {
            resolved = [[NSString stringWithUTF8String:path] stringByResolvingSymlinksInPath];
        }
    });
    return resolved;
}

static bool MVProcessIsWorker(pid_t pid)
{
    if (pid <= 0 || pid == getpid()) return false;

    NSString *expected = MVResolvedExecutablePath();
    if (expected.length == 0) return false;

    char actualPath[4096] = {0};
    if (proc_pidpath(pid, actualPath, sizeof(actualPath)) <= 0) return false;

    NSString *actual = [NSString stringWithUTF8String:actualPath];
    if (actual.length == 0) return false;

    if ([actual isEqualToString:expected]) return true;
    actual = [actual stringByResolvingSymlinksInPath];
    return [actual isEqualToString:expected];
}

static pid_t MVFindWorker(void)
{
    if (sMVWorkerPid > 0) {
        if (MVProcessIsWorker(sMVWorkerPid)) return sMVWorkerPid;

        // Это наш собственный ребёнок из MVSpawnWorker: если он ещё жив
        // (SIGCHLD игнорируется, мёртвые дети репаются ядром), совпадение
        // пути не требуется — proc_pidpath может врать/отказывать на
        // persona-процессах, а живой ребёнок и есть воркер.
        if (kill(sMVWorkerPid, 0) == 0 || errno == EPERM) {
            return sMVWorkerPid;
        }
        sMVWorkerPid = 0;
    }

    int bytes = proc_listpids(PROC_ALL_PIDS, 0, NULL, 0);
    if (bytes <= 0) return 0;

    int capacity = bytes + 64 * (int)sizeof(pid_t);
    pid_t *pids = (pid_t *)malloc((size_t)capacity);
    if (!pids) return 0;

    int used = proc_listpids(PROC_ALL_PIDS, 0, pids, capacity);
    if (used <= 0) {
        free(pids);
        return 0;
    }

    int count = used / (int)sizeof(pid_t);
    pid_t found = 0;
    for (int i = 0; i < count; i++) {
        pid_t pid = pids[i];
        if (pid > 0 && pid != getpid() && MVProcessIsWorker(pid)) {
            found = pid;
            break;
        }
    }
    free(pids);

    if (found > 0) sMVWorkerPid = found;
    return found;
}

static void MVEnsureReadyListener(void)
{
    if (MoggHudMode()) return;

    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        notify_register_dispatch(NOTIFY_READY_HUD, &sHudReadyToken, dispatch_get_main_queue(), ^(int token) {
            (void)token;
            sHudReady = true;
        });
        notify_register_dispatch("net.session.wstage", &sMVWorkerStageToken, dispatch_get_main_queue(), ^(int token) {
            uint64_t value = 0;
            if (notify_get_state(token, &value) == NOTIFY_STATUS_OK) {
                sMVWorkerStage = (int)value;
            }
        });
    });
}

static bool MVSpawnWorker(void)
{
    const char *executable = MVExecutablePath();
    if (!executable || executable[0] == 0) return false;

    // The worker is our direct child. Ignoring SIGCHLD lets the system reap it
    // automatically after Unload, so a dead worker never looks active via PID reuse.
    signal(SIGCHLD, SIG_IGN);

    char *const arguments[] = {
        (char *)executable,
        (char *)kMVWorkerArgument,
        NULL
    };

    posix_spawnattr_t attr;
    posix_spawnattr_init(&attr);
    posix_spawnattr_setpgroup(&attr, 0);
    posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP);
    posix_spawnattr_set_persona_np(&attr, 99, MV_PERSONA_FLAGS);
    posix_spawnattr_set_persona_uid_np(&attr, 0);
    posix_spawnattr_set_persona_gid_np(&attr, 0);

    pid_t pid = 0;
    sMVSpawnStage = 0;
    int result = posix_spawn(&pid, executable, NULL, &attr, arguments, environ);
    posix_spawnattr_destroy(&attr);

    if (result != 0) {
        sMVSpawnStage = 1;
        // Root persona can be unavailable on some setups. Keep the same spawn
        // path and group isolation, inheriting the app's persona instead.
        posix_spawnattr_init(&attr);
        posix_spawnattr_setpgroup(&attr, 0);
        posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP);
        result = posix_spawn(&pid, executable, NULL, &attr, arguments, environ);
        posix_spawnattr_destroy(&attr);
    }

    if (result != 0) {
        sMVSpawnStage = 2;
        result = posix_spawn(&pid, executable, NULL, NULL, arguments, environ);
    }

    sMVSpawnError = result;
    sMVSpawnPid = (result == 0) ? pid : 0;

    if (result != 0 || pid <= 0) return false;

    sMVWorkerPid = pid;
    return true;
}

bool MoggHudMode(void)
{
    return [[[NSProcessInfo processInfo] arguments] containsObject:@(kMVWorkerArgument)];
}

BOOL BGIsRunning(void)
{
    return MoggHudActive() ? YES : NO;
}

void BGSetRunning(BOOL isEnabled)
{
    if (isEnabled) {
        MoggHudStart();
    } else {
        MoggHudStop();
    }
}

void MoggHudStart(void)
{
    // Inside the worker (SpringBoard respawn) the main app shares our executable
    // path, so a path scan would mistake it for an existing worker. Only the
    // host app uses the scan to avoid spawning a duplicate.
    if (MoggHudMode()) {
        MVSpawnWorker();
        return;
    }

    MVEnsureReadyListener();
    if (MVFindWorker() > 0) return;

    sHudReady = false;
    sMVWorkerStage = -1;
    MVSpawnWorker();
}

void MoggHudStop(void)
{
    if (MoggHudMode()) {
        // Unload was pressed inside the overlay itself. Leave the event handler
        // first; the main app or the next launch can spin up a fresh worker.
        dispatch_async(dispatch_get_main_queue(), ^{
            _exit(0);
        });
        return;
    }

    MVEnsureReadyListener();
    pid_t pid = MVFindWorker();
    if (pid <= 0) {
        sHudReady = false;
        return;
    }

    sHudReady = false;
    notify_post(NOTIFY_DESTROY_HUD);
    kill(pid, SIGTERM);

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (kill(pid, 0) == 0) {
            kill(pid, SIGKILL);
        }
    });
    sMVWorkerPid = 0;
}

bool MoggHudActive(void)
{
    if (MoggHudMode()) {
        return MVFindWorker() > 0;
    }

    MVEnsureReadyListener();
    return sHudReady && MVFindWorker() > 0;
}

const char *MoggHudDebug(void)
{
    if (!MoggHudMode()) MVEnsureReadyListener();
    pid_t found = MVFindWorker();
    static char buffer[256];
    snprintf(buffer, sizeof(buffer),
             "spawnErr=%d stage=%d spawnPid=%d foundPid=%d ready=%d wstage=%d mode=%d",
             sMVSpawnError, sMVSpawnStage, (int)sMVSpawnPid, (int)found,
             sHudReady ? 1 : 0, sMVWorkerStage, MoggHudMode() ? 1 : 0);
    return buffer;
}
