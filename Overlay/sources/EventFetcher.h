
// ================================================================================
// Source published by: @imguisource_bot
// Follow: t.me/ImGui_Source_FIXNEY (ImGui Source)
// Backup: t.me/il2cpp_src (shit src 🧨)
// ================================================================================

//
//  EventFetcher.h
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <UIKit/UIKit.h>

@interface EventFetcher : NSObject
+ (NSInteger)receiveAXEventID:(NSInteger)pointId
           atGlobalCoordinate:(CGPoint)point
               withTouchPhase:(UITouchPhase)phase
                     inWindow:(UIWindow *)window
                       onView:(UIView *)view;
@end