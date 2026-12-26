
// ================================================================================
// Source code from @imguisource_bot
// Primary: t.me/ImGui_Source_FIXNEY (ImGui Source)
// Secondary: t.me/il2cpp_src (shit src 🧨)
// ================================================================================

//
//  HUDHelper.h
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <Foundation/Foundation.h>

#ifndef NOTIFY_DESTROY_HUD
#define NOTIFY_DESTROY_HUD "dev.metaware.external.destroyHUD"
#endif

BOOL IsHUDEnabled(void);
void SetHUDEnabled(BOOL isEnabled);

// Обёртки для переписанного tt.mm из pasta (Unload в Settings меню ESP).
BOOL BGIsRunning(void);
void BGSetRunning(BOOL isEnabled);