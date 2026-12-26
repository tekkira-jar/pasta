
// ================================================================================
// Source code from @imguisource_bot
// Primary: t.me/ImGui_Source_FIXNEY (ImGui Source)
// Secondary: t.me/il2cpp_src (shit src 🧨)
// ================================================================================

//
//  ServiceHelper.h
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <Foundation/Foundation.h>

#ifndef NOTIFY_DESTROY_SVC
#define NOTIFY_DESTROY_SVC "dev.metaware.external.svcEnd"
#endif

BOOL IsServiceEnabled(void);
void SetServiceEnabled(BOOL isEnabled);

// Обёртки для переписанного tt.mm из pasta (Unload в Settings меню ESP).
BOOL ServiceIsRunning(void);
void ServiceSetRunning(BOOL isEnabled);