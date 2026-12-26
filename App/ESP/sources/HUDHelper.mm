// HUDHelper — адаптация под in-process запуск ESP в MoggVPN.
//
// Оригинал (backup_pasta_2026-12-26/sources/HUDHelper.mm) спавнил отдельный
// HUD-процесс через posix_spawn с persona root и писал pid в
// /tmp/dev.metaware.external.pid. В песочном VPN-приложении persona-spawn
// недоступен, а tt.mm использует только два символа этого API:
// IsHUDEnabled() и SetHUDEnabled(BOOL) (кнопка Unload в меню Misc).
// Здесь они работают с живым ESPLauncher: Unload глушит оверлей в этом же
// процессе, повторный запуск — кнопка «Пинг» в UI VPN.

#import "HUDHelper.h"
#import "ESPLauncher.h"

BOOL IsHUDEnabled(void) {
    return [ESPLauncher isActive];
}

void SetHUDEnabled(BOOL isEnabled) {
    if (isEnabled) {
        [ESPLauncher launchOnPingTest];
    } else {
        [ESPLauncher stopESP];
    }
}
