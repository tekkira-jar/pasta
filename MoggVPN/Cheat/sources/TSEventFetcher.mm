
// ================================================================================
// Find more on @imguisource_bot | @ImGui_Source_FIXNEY | @il2cpp_src
// ================================================================================

//
//  MVEventBridge.mm
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <dlfcn.h>
#import <string.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/message.h>
#include "obfusheader.h"
#import "TSEventFetcher.h"
#import "UIEvent+Private.h"
#import "UITouch-KIFAdditions.h"
#import "UIApplication+Private.h"

static NSArray *_safeTouchAry = nil;
static NSMutableArray *_touchAry = nil;
static NSMutableArray *_livingTouchAry = nil;
static CFRunLoopSourceRef _source = NULL;

static UITouch *toRemove = nil;
static UITouch *toStationarify = nil;

static void __MVEventBridgeCallback(void *info)
{
  static UIApplication *app = [UIApplication sharedApplication];
  UIEvent *event = ((id(*)(id,SEL))objc_msgSend)(app, sel_registerName(OBF("_touchesEvent")));
  
  // to retain objects from being released
  ((void(*)(id,SEL))objc_msgSend)(event, sel_registerName(OBF("_clearTouches")));

  NSArray *myAry = _safeTouchAry;
  for (UITouch *aTouch in myAry)
  {
    switch (aTouch.phase) {
    case UITouchPhaseEnded:
    case UITouchPhaseCancelled:
      toRemove = aTouch;
      break;
    case UITouchPhaseBegan:
      toStationarify = aTouch;
      break;
    default:
      break;
    }

    ((void(*)(id,SEL,id,BOOL))objc_msgSend)(event, sel_registerName(OBF("_addTouch:forDelayedDelivery:")), aTouch, NO);
  }

  [app sendEvent:event];
}

@implementation MVEventBridge

+ (void)mvStart
{
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    _livingTouchAry = [[NSMutableArray alloc] init];
    _touchAry = [[NSMutableArray alloc] init];

    for (NSInteger i = 0; i < 100; i++)
    {
      UITouch *touch = [[UITouch alloc] initNewTouch];
      [touch mvSetPhase:UITouchPhaseEnded];
      [_touchAry addObject:touch];
    }

    CFRunLoopSourceContext context;
    memset(&context, 0, sizeof(CFRunLoopSourceContext));
    context.perform = __MVEventBridgeCallback;

    _source = CFRunLoopSourceCreate(kCFAllocatorDefault, -2, &context);
    CFRunLoopRef loop = CFRunLoopGetMain();
    CFRunLoopAddSource(loop, _source, kCFRunLoopCommonModes);
  });
}

+ (NSInteger)mvSend:(NSInteger)eventId
                   at:(CGPoint)coordinate
                phase:(UITouchPhase)phase
                  win:(UIWindow *)window
                 view:(UIView *)view
{
  BOOL deleted = NO;
  UITouch *touch = nil;
  BOOL needsCopy = NO;

  if (toRemove != nil)
  {
    touch = toRemove;
    toRemove = nil;
    [_livingTouchAry removeObjectIdenticalTo:touch];
    deleted = YES;
    needsCopy = YES;
  }

  if (toStationarify != nil)
  {
    // in case this is changed during the operations
    touch = toStationarify;
    toStationarify = nil;
    if (touch.phase == UITouchPhaseBegan)
      [touch mvSetPhase:UITouchPhaseStationary];
  }

  eventId -= 1;

  // ideally should be phase began when this hit
  // but if by any means other phases come... well lets be forgiving
  touch = _touchAry[eventId];
  BOOL oldState = [_livingTouchAry containsObject:touch];
  BOOL newState = !oldState;
  if (newState)
  {
    if (phase == UITouchPhaseEnded || phase == UITouchPhaseCancelled)
      return deleted;
    touch = [[UITouch alloc] initAt:coordinate win:window view:view];
    [_livingTouchAry addObject:touch];
    [_touchAry setObject:touch atIndexedSubscript:eventId];
    needsCopy = YES;
  }
  else
  {
    // Первый Moved сразу применяем: раньше он выбрасывался, и пан-жест в HUD
    // не получал движения в начале протяжки — меню не таскалось.
    [touch mvMoveTo:coordinate];
  }

  [touch mvSetPhase:phase];
  
  if (needsCopy)
  {
    CFTypeRef delayRelease = CFBridgingRetain(_safeTouchAry);
    _safeTouchAry = [[NSArray alloc] initWithArray:_livingTouchAry copyItems:NO];
    CFBridgingRelease(delayRelease);
  }

  CFRunLoopSourceSignal(_source);
  return deleted;
}

@end
