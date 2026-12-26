
// ================================================================================
// Source code from @imguisource_bot
// Primary: t.me/ImGui_Source_FIXNEY (ImGui Source)
// Secondary: t.me/il2cpp_src (shit src 🧨)
// ================================================================================

//
//  OverlayHelper.h
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <Foundation/Foundation.h>

#ifndef NOTIFY_DESTROY_OVERLAY
#define NOTIFY_DESTROY_OVERLAY "dev.metaware.external.destroyOverlay"
#endif

BOOL IsOverlayEnabled(void);
void SetOverlayEnabled(BOOL isEnabled);

// Обёртки для переписанного tt.mm из pasta (Unload в Settings меню ESP).
BOOL OverlayIsRunning(void);
void OverlaySetRunning(BOOL isEnabled);