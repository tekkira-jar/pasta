
// ================================================================================
// Protected source: @imguisource_bot
// Official channels: t.me/ImGui_Source_FIXNEY & t.me/il2cpp_src
// ================================================================================

//
//  HUDHelper.mm
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <cstdint>
#import <errno.h>
#import <spawn.h>
#import <signal.h>
#import <notify.h>
#import "rootless.h"
#import <mach-o/dyld.h>
#import <libproc.h>

#import "HUDHelper.h"
#include "obfusheader.h"
#import "MoggBridge.h"

extern "C" char **environ;

#define POSIX_SPAWN_PERSONA_FLAGS_OVERRIDE 1
extern "C" int posix_spawnattr_set_persona_np(const posix_spawnattr_t* __restrict, uid_t, uint32_t);
extern "C" int posix_spawnattr_set_persona_uid_np(const posix_spawnattr_t* __restrict, uid_t);
extern "C" int posix_spawnattr_set_persona_gid_np(const posix_spawnattr_t* __restrict, uid_t);

bool MoggHudMode(void)
{
    return [[[NSProcessInfo processInfo] arguments] containsObject:@"--daemon"];
}

BOOL BGIsRunning(void)
{
    NSString *pidPath = ROOT_PATH_NS(PID_PATH);
    NSString *pidString = [NSString stringWithContentsOfFile:pidPath
                                                     encoding:NSUTF8StringEncoding
                                                        error:nil];
    if (pidString.length == 0) return NO;

    pid_t pid = (pid_t)pidString.intValue;
    if (pid <= 0) {
        unlink(pidPath.fileSystemRepresentation);
        return NO;
    }

    // PID мог остаться после аварийного завершения HUD или быть уже переиспользован
    // системой. Одного kill(pid, 0) недостаточно: он проверяет существование PID,
    // но не то, что это именно наш HUD-процесс.
    int signalResult = kill(pid, 0);
    if (signalResult != 0 && errno != EPERM) {
        unlink(pidPath.fileSystemRepresentation);
        return NO;
    }

    // proc_pidpath() accepts a caller-provided buffer; 4 KiB is ample for iOS paths.
    char processPath[4096] = {0};
    int pathLength = proc_pidpath(pid, processPath, sizeof(processPath));
    if (pathLength <= 0) {
        unlink(pidPath.fileSystemRepresentation);
        return NO;
    }

    NSString *actualPath = [[NSString stringWithUTF8String:processPath] stringByResolvingSymlinksInPath];
    NSString *expectedPath = [[[NSBundle mainBundle] executablePath] stringByResolvingSymlinksInPath];
    if (actualPath.length == 0 || expectedPath.length == 0 ||
        ![actualPath isEqualToString:expectedPath]) {
        // PID-файл принадлежит уже не нашему процессу — не трогаем чужой PID.
        unlink(pidPath.fileSystemRepresentation);
        return NO;
    }

    return YES;
}

void BGSetRunning(BOOL isEnabled)
{
    posix_spawnattr_t attr;
    posix_spawnattr_init(&attr);

    posix_spawnattr_set_persona_np(&attr, 99, POSIX_SPAWN_PERSONA_FLAGS_OVERRIDE);
    posix_spawnattr_set_persona_uid_np(&attr, 0);
    posix_spawnattr_set_persona_gid_np(&attr, 0);

    static char *executablePath = NULL;
    uint32_t executablePathSize = 0;
    _NSGetExecutablePath(NULL, &executablePathSize);
    executablePath = (char *)calloc(1, executablePathSize);
    _NSGetExecutablePath(executablePath, &executablePathSize);

    if (isEnabled)
    {
        const char *args[] = { executablePath, "--daemon", NULL };
        pid_t task_pid = 0;
        int rc = -1;

        posix_spawnattr_setpgroup(&attr, 0);
        posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP);
        rc = posix_spawn(&task_pid, executablePath, NULL, &attr, (char **)args, environ);
        posix_spawnattr_destroy(&attr);

        if (rc != 0)
        {
            // Fall back to inheriting the app's persona/sandbox if root persona is unavailable.
            posix_spawnattr_init(&attr);
            posix_spawnattr_setpgroup(&attr, 0);
            posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP);
            rc = posix_spawn(&task_pid, executablePath, NULL, &attr, (char **)args, environ);
            posix_spawnattr_destroy(&attr);
        }
        if (rc != 0)
        {
            rc = posix_spawn(&task_pid, executablePath, NULL, NULL, (char **)args, environ);
        }
    }
    else
    {
        NSString *pidString = [NSString stringWithContentsOfFile:ROOT_PATH_NS(PID_PATH)
                                                        encoding:NSUTF8StringEncoding
                                                           error:nil];

        if (pidString)
        {
            pid_t pid = (pid_t)[pidString intValue];

            // Порядок принципиален, менять нельзя.
            //
            // Unload жмут не только из лоадера, но и изнутри оверлея (Misc ->
            // Unload в меню). Тогда pid здесь — это pid вызывающего процесса, и
            // kill(pid, SIGKILL) убивает нас прямо на этой строке: до unlink дело
            // не доходит, pid-файл остаётся лежать.
            //
            // Дальше в дело вступает то, что HUD — дочерний процесс лоадера
            // (posix_spawn выше вызывается из RootViewController). Убитый ребёнок
            // висит зомби, родитель его не wait-ит, а kill(zombie_pid, 0)
            // возвращает 0 — «процесс существует». BGIsRunning() читает
            // оставшийся файл, получает этот 0 и рапортует «жив». Кнопка в
            // лоадере навсегда залипает на Unload, а следующее нажатие поднимает
            // второй HUD.
            //
            // Поэтому метку снимаем ПЕРВОЙ — она и есть единственный источник
            // правды для BGIsRunning(). Уведомление и kill идут после.
            unlink([ROOT_PATH_NS(PID_PATH) UTF8String]);
            notify_post(NOTIFY_DESTROY_HUD);
            kill(pid, SIGKILL);
        }
    }
}

void MoggHudStart(void)
{
    static bool sStarting = false;
    if (sStarting || BGIsRunning()) return;

    sStarting = true;
    signal(SIGCHLD, SIG_IGN);
    BGSetRunning(YES);

    // HUD пишет PID уже из отделившегося daemon-процесса. Даём ему время
    // пройти fork/setsid и записать PID; если этого не произошло, разрешаем
    // повторное нажатие вместо вечной блокировки запуска.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!BGIsRunning()) {
            NSLog(@"[MoggVPN] HUD не запустился: PID-файл отсутствует или процесс не найден.");
        }
        sStarting = false;
    });
}

void MoggHudStop(void)
{
    BGSetRunning(NO);
}

bool MoggHudActive(void)
{
    return BGIsRunning() ? true : false;
}
