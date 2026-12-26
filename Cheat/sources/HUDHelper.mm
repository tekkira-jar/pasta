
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
#import <stdio.h>
#import <unistd.h>
#import <string.h>
#import <spawn.h>
#import <signal.h>
#import <notify.h>
#import "rootless.h"
#import <mach-o/dyld.h>

#import "HUDHelper.h"
#import "MoggBridge.h"

extern "C" char **environ;

#define POSIX_SPAWN_PERSONA_FLAGS_OVERRIDE 1
extern "C" int posix_spawnattr_set_persona_np(const posix_spawnattr_t* __restrict, uid_t, uint32_t);
extern "C" int posix_spawnattr_set_persona_uid_np(const posix_spawnattr_t* __restrict, uid_t);
extern "C" int posix_spawnattr_set_persona_gid_np(const posix_spawnattr_t* __restrict, uid_t);

BOOL IsHUDEnabled(void)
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

void SetHUDEnabled(BOOL isEnabled)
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
        posix_spawnattr_setpgroup(&attr, 0);
        posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETPGROUP);

        pid_t task_pid;
        const char *args[] = { executablePath, "-hud", NULL };
        posix_spawn(&task_pid, executablePath, NULL, &attr, (char **)args, environ);
        posix_spawnattr_destroy(&attr);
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
            // возвращает 0 — «процесс существует». IsHUDEnabled() читает
            // оставшийся файл, получает этот 0 и рапортует «жив». Кнопка в
            // лоадере навсегда залипает на Unload, а следующее нажатие поднимает
            // второй HUD.
            //
            // Поэтому метку снимаем ПЕРВОЙ — она и есть единственный источник
            // правды для IsHUDEnabled(). Уведомление и kill идут после.
            unlink([ROOT_PATH_NS(PID_PATH) UTF8String]);
            notify_post(NOTIFY_DESTROY_HUD);
            kill(pid, SIGKILL);
        }
    }
}

// ── Мост для SwiftUI-приложения (Host) ────────────────────────────────────
// Семантика — оригинальная калькуляторная: SetHUDEnabled спавнит "-hud"
// воркер через posix_spawn (persona root), демон пишет pid-файл,
// IsHUDEnabled проверяет его + живость pid.

BOOL BGIsRunning(void)
{
    return IsHUDEnabled();
}

void BGSetRunning(BOOL isEnabled)
{
    SetHUDEnabled(isEnabled);
}

bool MoggHudMode(void)
{
    return [[[NSProcessInfo processInfo] arguments] containsObject:@"-hud"];
}

void MoggHudStart(void)
{
    if (IsHUDEnabled()) return;
    SetHUDEnabled(YES);
}

void MoggHudStop(void)
{
    SetHUDEnabled(NO);
}

bool MoggHudActive(void)
{
    return IsHUDEnabled();
}

const char *MoggHudDebug(void)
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
    snprintf(buffer, sizeof(buffer),
             "spawnErr=0 stage=0 spawnPid=%d foundPid=%d ready=%d wstage=-1 mode=%d",
             (int)pid, alive ? (int)pid : 0, pid > 0 ? 1 : 0,
             MoggHudMode() ? 1 : 0);
    return buffer;
}
