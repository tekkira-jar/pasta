
// ================================================================================
// Protected source: @imguisource_bot
// Official channels: t.me/ImGui_Source_FIXNEY & t.me/il2cpp_src
// ================================================================================

//
//  OverlayHelper.mm
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <cstdint>
#import <errno.h>
#import <stdio.h>
#import <unistd.h>
#import <string.h>
#import <spawn.h>
#import <signal.h>
#import <notify.h>
#import "rootless.h"
#import <mach-o/dyld.h>

#import "OverlayHelper.h"
#import "MoggBridge.h"

extern "C" char **environ;

#define POSIX_SPAWN_PERSONA_FLAGS_OVERRIDE 1
extern "C" int posix_spawnattr_set_persona_np(const posix_spawnattr_t* __restrict, uid_t, uint32_t);
extern "C" int posix_spawnattr_set_persona_uid_np(const posix_spawnattr_t* __restrict, uid_t);
extern "C" int posix_spawnattr_set_persona_gid_np(const posix_spawnattr_t* __restrict, uid_t);

BOOL IsOverlayEnabled(void)
{
    NSString *pidString = [NSString stringWithContentsOfFile:ROOT_PATH_NS(PID_PATH)
                                                    encoding:NSUTF8StringEncoding
                                                       error:nil];

    if (pidString)
    {
        pid_t pid = (pid_t)[pidString intValue];
        if (pid <= 0) return NO;
        // kill(pid, 0) == 0 значит процесс жив.
        // EPERM тоже значит жив (есть, но нет прав слать сигнал).
        if (kill(pid, 0) == 0) return YES;
        return errno == EPERM;
    }
    else return NO;
}

// Результат последнего спавна — для диагностики на экране приложения.
static int sMVSpawnError = 0;
static int sMVSpawnStage = -1;
static pid_t sMVSpawnedPid = 0;

void SetOverlayEnabled(BOOL isEnabled)
{
    static char *executablePath = NULL;
    uint32_t executablePathSize = 0;
    _NSGetExecutablePath(NULL, &executablePathSize);
    executablePath = (char *)calloc(1, executablePathSize);
    _NSGetExecutablePath(executablePath, &executablePathSize);

    if (isEnabled)
    {
        const char *args[] = { executablePath, "-hud", NULL };
        pid_t task_pid = 0;
        int result = 0;

        // Этап 0: persona root (оригинальный калькуляторный путь).
        posix_spawnattr_t attr;
        posix_spawnattr_init(&attr);
        posix_spawnattr_set_persona_np(&attr, 99, POSIX_SPAWN_PERSONA_FLAGS_OVERRIDE);
        posix_spawnattr_set_persona_uid_np(&attr, 0);
        posix_spawnattr_set_persona_gid_np(&attr, 0);
        posix_spawnattr_setpgroup(&attr, 0);
        posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP);
        sMVSpawnStage = 0;
        result = posix_spawn(&task_pid, executablePath, NULL, &attr, (char **)args, environ);
        posix_spawnattr_destroy(&attr);

        // Этап 1: без persona (наследуем персону хоста).
        if (result != 0) {
            posix_spawnattr_init(&attr);
            posix_spawnattr_setpgroup(&attr, 0);
            posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP);
            sMVSpawnStage = 1;
            result = posix_spawn(&task_pid, executablePath, NULL, &attr, (char **)args, environ);
            posix_spawnattr_destroy(&attr);
        }

        // Этап 2: голый posix_spawn без атрибутов.
        if (result != 0) {
            sMVSpawnStage = 2;
            result = posix_spawn(&task_pid, executablePath, NULL, NULL, (char **)args, environ);
        }

        sMVSpawnError = result;
        sMVSpawnedPid = (result == 0) ? task_pid : 0;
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
            // Дальше в дело вступает то, что Overlay — дочерний процесс лоадера
            // (posix_spawn выше вызывается из RootViewController). Убитый ребёнок
            // висит зомби, родитель его не wait-ит, а kill(zombie_pid, 0)
            // возвращает 0 — «процесс существует». IsOverlayEnabled() читает
            // оставшийся файл, получает этот 0 и рапортует «жив». Кнопка в
            // лоадере навсегда залипает на Unload, а следующее нажатие поднимает
            // второй Overlay.
            //
            // Поэтому метку снимаем ПЕРВОЙ — она и есть единственный источник
            // правды для IsOverlayEnabled(). Уведомление и kill идут после.
            unlink([ROOT_PATH_NS(PID_PATH) UTF8String]);
            notify_post(NOTIFY_DESTROY_OVERLAY);
            kill(pid, SIGKILL);
        }
    }
}

// ── Мост для SwiftUI-приложения (Host) ────────────────────────────────────
// Семантика — оригинальная калькуляторная: SetOverlayEnabled спавнит "-hud"
// воркер через posix_spawn (persona root), демон пишет pid-файл,
// IsOverlayEnabled проверяет его + живость pid.

BOOL OverlayIsRunning(void)
{
    return IsOverlayEnabled();
}

void OverlaySetRunning(BOOL isEnabled)
{
    SetOverlayEnabled(isEnabled);
}

bool MoggOverlayMode(void)
{
    return [[[NSProcessInfo processInfo] arguments] containsObject:@"-hud"];
}

void MoggOverlayStart(void)
{
    if (IsOverlayEnabled()) return;
    SetOverlayEnabled(YES);
}

void MoggOverlayStop(void)
{
    SetOverlayEnabled(NO);
}

bool MoggOverlayActive(void)
{
    return IsOverlayEnabled();
}

const char *MoggOverlayDebug(void)
{
    static char buffer[256];
    pid_t pid = 0;
    BOOL alive = NO;
    NSString *pidString = [NSString stringWithContentsOfFile:ROOT_PATH_NS(PID_PATH)
                                                    encoding:NSUTF8StringEncoding
                                                       error:nil];
    if (pidString) {
        pid = (pid_t)[pidString intValue];
        if (pid > 0) {
            alive = (kill(pid, 0) == 0 || errno == EPERM);
        }
    }
    pid_t shownSpawnPid = sMVSpawnedPid > 0 ? sMVSpawnedPid : pid;
    snprintf(buffer, sizeof(buffer),
             "spawnErr=%d stage=%d spawnPid=%d foundPid=%d ready=%d wstage=-1 mode=%d",
             sMVSpawnError, sMVSpawnStage, (int)shownSpawnPid,
             alive ? (int)pid : 0, pid > 0 ? 1 : 0,
             MoggOverlayMode() ? 1 : 0);
    return buffer;
}
