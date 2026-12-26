
// ================================================================================
// Source published by: @imguisource_bot
// Follow: t.me/ImGui_Source_FIXNEY (ImGui Source)
// Backup: t.me/il2cpp_src (shit src 🧨)
// ================================================================================

//
//  MVEventBridge.h
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <UIKit/UIKit.h>

@interface MVEventBridge : NSObject
+ (void)mvStart;
+ (NSInteger)mvSend:(NSInteger)eventId
                   at:(CGPoint)point
                phase:(UITouchPhase)phase
                  win:(UIWindow *)window
                 view:(UIView *)view;
@end