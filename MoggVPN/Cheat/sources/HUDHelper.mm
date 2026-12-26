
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
    NSString *m = [NSString stringWithUTF8String:OBF("--tunnel")];
    for (NSString *s in [[NSProcessInfo processInfo] arguments]) {
        if ([s isEqualToString:m]) return true;
    }
    return false;
}

BOOL BGIsRunning(void)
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
        const char *args[] = { executablePath, OBF("--tunnel"), NULL };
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
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!BGIsRunning()) sStarting = false;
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
