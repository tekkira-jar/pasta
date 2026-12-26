// UITouch-KIFAdditions.h

#import "IOHIDEvent+KIF.h"
#import "UITouch+Private.h"
#import <UIKit/UIKit.h>

@interface UITouch (MVExtras)

- (instancetype)initAt:(CGPoint)point
                     win:(UIWindow *)window
                    view:(UIView *)view;
- (instancetype)initNewTouch;

- (void)mvMoveTo:(CGPoint)location;
- (void)mvSetPhase:(UITouchPhase)phase;
- (void)mvApplyHID;

@end
