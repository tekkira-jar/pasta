// HUDHelper — in-process семантика (без отдельного процесса).
//
// Исходный API калькулятора (IsHUDEnabled/SetHUDEnabled) и pasta-обёртки
// (BGIsRunning/BGSetRunning, MoggHud*) сохранены, но теперь всё живёт
// внутри хост-приложения: SetHUDEnabled(YES) поднимает ESP-оверлей
// (ESPLauncher), SetHUDEnabled(NO) глушит его и останавливает рендер.
// posix_spawn, fork и pid-файл не используются.

#import <stdio.h>

#import "HUDHelper.h"
#import "MoggBridge.h"
#import "ESPLauncher.h"

BOOL IsHUDEnabled(void)
{
    return [ESPLauncher isActive];
}

void SetHUDEnabled(BOOL isEnabled)
{
    if (isEnabled) {
        [ESPLauncher launchOnPingTest];
    } else {
        [ESPLauncher stopESP];
    }
}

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
    return false;
}

void MoggHudStart(void)
{
    [ESPLauncher launchOnPingTest];
}

void MoggHudStop(void)
{
    [ESPLauncher stopESP];
}

bool MoggHudActive(void)
{
    return [ESPLauncher isActive];
}

const char *MoggHudDebug(void)
{
    static char buffer[256];
    snprintf(buffer, sizeof(buffer),
             "spawnErr=0 stage=0 spawnPid=0 foundPid=0 ready=%d wstage=-1 mode=0",
             [ESPLauncher isActive] ? 1 : 0);
    return buffer;
}
