// UITouch-KIFAdditions.m

#import "UITouch-KIFAdditions.h"
#import <objc/runtime.h>
#import <objc/message.h>
#include "obfusheader.h"

static inline void mvSetObj(id o, const char *s, id v) {
  ((void(*)(id,SEL,id))objc_msgSend)(o, sel_registerName(s), v);
}
static inline void mvSetBool(id o, const char *s, BOOL v) {
  ((void(*)(id,SEL,BOOL))objc_msgSend)(o, sel_registerName(s), v);
}
static inline void mvSetInt(id o, const char *s, NSInteger v) {
  ((void(*)(id,SEL,NSInteger))objc_msgSend)(o, sel_registerName(s), v);
}
static inline void mvSetDouble(id o, const char *s, double v) {
  ((void(*)(id,SEL,double))objc_msgSend)(o, sel_registerName(s), v);
}
static inline void mvSetLoc(id o, const char *s, CGPoint p, BOOL r) {
  ((void(*)(id,SEL,CGPoint,BOOL))objc_msgSend)(o, sel_registerName(s), p, r);
}
static inline void mvSetPtr(id o, const char *s, void *v) {
  ((void(*)(id,SEL,void *))objc_msgSend)(o, sel_registerName(s), v);
}

@implementation UITouch (MVExtras)

- (instancetype)initAt:(CGPoint)point
                     win:(UIWindow *)window
                    view:(UIView *)view
{
  self = [super init];
  if (self == nil)
    return nil;

  mvSetObj(self, OBF("setWindow:"), window);
  mvSetLoc(self, OBF("_setLocationInWindow:resetPrevious:"), point, YES);

  UIView *hitTestView = view;

  mvSetObj(self, OBF("setView:"), hitTestView);
  mvSetInt(self, OBF("setPhase:"), UITouchPhaseBegan);
  if (![[NSProcessInfo processInfo] isiOSAppOnMac] &&
      ![[NSProcessInfo processInfo] isMacCatalystApp])
  {
    mvSetBool(self, OBF("_setIsTapToClick:"), NO);
  }
  else
  {
    mvSetBool(self, OBF("_setIsFirstTouchForView:"), YES);
    mvSetBool(self, OBF("setIsTap:"), NO);
  }

  mvSetDouble(self, OBF("setTimestamp:"), [[NSProcessInfo processInfo] systemUptime]);

  if ([self respondsToSelector:sel_registerName(OBF("setGestureView:"))])
    mvSetObj(self, OBF("setGestureView:"), hitTestView);

  [self mvApplyHID];
  return self;
}

- (instancetype)initNewTouch
{
  self = [super init];
  if (self == nil)
    return nil;

  NSArray *scenes =
      [[[UIApplication sharedApplication] connectedScenes] allObjects];
  NSArray *windows = nil;
  if (scenes.count > 0)
    windows = [[scenes objectAtIndex:0] windows];
  if (windows.count == 0)
    windows = [[UIApplication sharedApplication] windows];
  UIWindow *window = [windows lastObject];
  CGPoint point = CGPointMake(0, 0);

  mvSetObj(self, OBF("setWindow:"), window);
  mvSetLoc(self, OBF("_setLocationInWindow:resetPrevious:"), point, YES);

  UIView *hitTestView = [window hitTest:point withEvent:nil];

  mvSetObj(self, OBF("setView:"), hitTestView);
  mvSetInt(self, OBF("setPhase:"), UITouchPhaseEnded);

  if (![[NSProcessInfo processInfo] isiOSAppOnMac] &&
      ![[NSProcessInfo processInfo] isMacCatalystApp])
  {
    mvSetBool(self, OBF("_setIsTapToClick:"), NO);
  }
  else
  {
    mvSetBool(self, OBF("_setIsFirstTouchForView:"), YES);
    mvSetBool(self, OBF("setIsTap:"), NO);
  }

  mvSetDouble(self, OBF("setTimestamp:"), [[NSProcessInfo processInfo] systemUptime]);

  if ([self respondsToSelector:sel_registerName(OBF("setGestureView:"))])
    mvSetObj(self, OBF("setGestureView:"), hitTestView);

  [self mvApplyHID];
  return self;
}

- (void)mvMoveTo:(CGPoint)location
{
  mvSetDouble(self, OBF("setTimestamp:"), [[NSProcessInfo processInfo] systemUptime]);
  mvSetLoc(self, OBF("_setLocationInWindow:resetPrevious:"), location, NO);
}

- (void)mvSetPhase:(UITouchPhase)phase
{
  mvSetDouble(self, OBF("setTimestamp:"), [[NSProcessInfo processInfo] systemUptime]);
  mvSetInt(self, OBF("setPhase:"), phase);
}

- (void)mvApplyHID
{
  IOHIDEventRef event = mvBuildHIDEvent(@[ self ]);
  mvSetPtr(self, OBF("_setHidEvent:"), (void *)event);
  CFRelease(event);
}

@end
