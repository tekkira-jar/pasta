
// ================================================================================
// Protected source: @imguisource_bot
// Official channels: t.me/ImGui_Source_FIXNEY & t.me/il2cpp_src
// ================================================================================

//
//  HUDApp.mm
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <notify.h>
#import <signal.h>
#import <unistd.h>
#import "rootless.h"
#import <mach-o/dyld.h>
#import <sys/utsname.h>
#import <objc/runtime.h>
#import <objc/message.h>

#import "HUDHelper.h"
#include "obfusheader.h"
#import "MoggBridge.h"
#import "TSEventFetcher.h"
#import "BackboardServices.h"
#import "AXEventRepresentation.h"
#import "UIApplication+Private.h"

NSString *mDeviceModel(void) {
    struct utsname systemInfo;
    uname(&systemInfo);
    return [NSString stringWithCString:systemInfo.machine encoding:NSUTF8StringEncoding];
}

void _HUDEventCallback(void *target, void *refcon, IOHIDServiceRef service, IOHIDEventRef event)
{
    static UIApplication *app = [UIApplication sharedApplication];
    
    // iOS 15.1+ has a new API for handling HID events.
    if (@available(iOS 15.1, *)) {}
    else {
        ((void(*)(id,SEL,IOHIDEventRef))objc_msgSend)(app, sel_registerName(OBF("_enqueueHIDEvent:")), event);
    }

    BOOL shouldUseAXEvent = YES;  // Always use AX events now...

    BOOL isExactly15 = NO;
    static NSOperatingSystemVersion version = [[NSProcessInfo processInfo] operatingSystemVersion];
    if (version.majorVersion == 15 && version.minorVersion == 0 && version.patchVersion == 0) {
        NSString *deviceModel = mDeviceModel();
        if (![deviceModel hasPrefix:@"iPhone13,"] && ![deviceModel hasPrefix:@"iPhone14,"]) { // iPhone 12 & 13 Series
            isExactly15 = YES;
        }
    }

    if (@available(iOS 15.0, *)) {
        shouldUseAXEvent = !isExactly15;
    } else {
        shouldUseAXEvent = NO;
    }

    if (shouldUseAXEvent)
    {
        static Class AXEventRepresentationCls = nil;
        static dispatch_once_t onceToken;
        dispatch_once(&onceToken, ^{
            [[NSBundle bundleWithPath:@"/System/Library/PrivateFrameworks/AccessibilityUtilities.framework"] load];
            AXEventRepresentationCls = objc_getClass("AXEventRepresentation");
        });

        AXEventRepresentation *rep = [AXEventRepresentationCls representationWithHIDEvent:event hidStreamIdentifier:@"UIApplicationEvents"];

        /* I don't like this. It's too hacky, but it works. */
        {
            dispatch_async(dispatch_get_main_queue(), ^(void) {
                static UIWindow *keyWindow = nil;
                static dispatch_once_t onceToken;
                dispatch_once(&onceToken, ^{
                    keyWindow = [[app windows] firstObject];
                });

                UIView *keyView = [keyWindow hitTest:[rep location] withEvent:nil];

                UITouchPhase phase = UITouchPhaseEnded;
                if ([rep isTouchDown])
                    phase = UITouchPhaseBegan;
                else if ([rep isMove])
                    phase = UITouchPhaseMoved;
                else if ([rep isCancel])
                    phase = UITouchPhaseCancelled;
                else if ([rep isLift] || [rep isInRange] || [rep isInRangeLift])
                    phase = UITouchPhaseEnded;

                id hand = [rep valueForKey:@(OBF("handInfo"))];
                NSArray *paths = [hand valueForKey:@(OBF("paths"))];
                NSInteger pointerId = [[[paths firstObject] valueForKey:@(OBF("pathIdentity"))] integerValue];
                if (pointerId > 0)
                    [MVEventBridge mvSend:MIN(MAX(pointerId, 1), 98) at:[rep location] phase:phase win:keyWindow view:keyView];
            });
        }
    }
}

extern "C" {
typedef struct __IOHIDEventSystemClient *IOHIDEventSystemClientRef;
typedef void (*PWIOHIDEventCallback)(void *target, void *refcon, IOHIDServiceRef service, IOHIDEventRef event);
IOHIDEventSystemClientRef IOHIDEventSystemClientCreateWithType(CFAllocatorRef allocator, int type, CFDictionaryRef properties);
void IOHIDEventSystemClientScheduleWithRunLoop(IOHIDEventSystemClientRef client, CFRunLoopRef runLoop, CFStringRef mode);
void IOHIDEventSystemClientRegisterEventCallback(IOHIDEventSystemClientRef client, PWIOHIDEventCallback callback, void *target, void *refcon);
int IOHIDEventGetType(IOHIDEventRef event);
CFArrayRef IOHIDEventGetChildren(IOHIDEventRef event);
CFIndex IOHIDEventGetIntegerValue(IOHIDEventRef event, uint32_t field);
double IOHIDEventGetFloatValue(IOHIDEventRef event, uint32_t field);
}

bool PWPointIsInMenu(CGPoint point);

static const int kPWHIDTypeDigitizer = 11;
static const uint32_t kPWHIDFieldX = 0xB0000;
static const uint32_t kPWHIDFieldY = 0xB0001;
static const uint32_t kPWHIDFieldIdentity = 0xB0006;
static const uint32_t kPWHIDFieldEventMask = 0xB0007;
static const uint32_t kPWHIDFieldTouch = 0xB0009;
static const CFIndex kPWHIDMaskTouch = 1 << 1;
static const CFIndex kPWHIDMaskCancel = 1 << 7;

static const CFTimeInterval kPWFingersTogether = 0.15;   // second finger after the first
static const CFTimeInterval kPWTapMaxDuration = 0.35;    // first finger down to last finger up
static const CFTimeInterval kPWDoubleTapInterval = 0.5;  // first tap up to second tap down
static const CFTimeInterval kPWStuckFingerAge = 5.0;     // a lift can be missed; don't block the gesture forever
static const CGFloat kPWTapMaxMovement = 30.0;
static const CGFloat kPWDoubleTapDistance = 120.0;
static const int kPWMaxFingers = 10;

typedef struct {
    CFIndex identity;
    CGPoint down;
    CFAbsoluteTime time;
} PWFinger;

static PWFinger sFingers[kPWMaxFingers];
static int sFingerCount = 0;
static bool sGestureValid = false;
static CFAbsoluteTime sGestureStart = 0;
static int sGestureFingers = 0;
static CGPoint sGestureSum;

static int PWFindFinger(CFIndex identity)
{
    for (int i = 0; i < sFingerCount; i++) {
        if (sFingers[i].identity == identity) return i;
    }
    return -1;
}

static void PWRemoveFinger(int index)
{
    sFingers[index] = sFingers[--sFingerCount];
}

static CFAbsoluteTime sLastTapEnd = 0;

static void PWTwoFingerTapEnded(CFAbsoluteTime start, CFAbsoluteTime end, CGPoint center)
{
    static CGPoint lastCenter;

    if (sLastTapEnd != 0 && start - sLastTapEnd < kPWDoubleTapInterval &&
        hypot(center.x - lastCenter.x, center.y - lastCenter.y) < kPWDoubleTapDistance) {
        sLastTapEnd = 0;
        [[NSNotificationCenter defaultCenter] postNotificationName:@"sx.toggle" object:nil];
        return;
    }
    sLastTapEnd = end;
    lastCenter = center;
}

static void PWHandleFinger(IOHIDEventRef finger)
{
    if (IOHIDEventGetType(finger) != kPWHIDTypeDigitizer) return;

    CFIndex mask = IOHIDEventGetIntegerValue(finger, kPWHIDFieldEventMask);
    if (mask & kPWHIDMaskCancel) {
        sFingerCount = 0;
        sGestureValid = false;
        return;
    }
    if (!(mask & kPWHIDMaskTouch)) return;

    // Digitizer coordinates are normalized to the portrait panel.
    CGSize screen = UIScreen.mainScreen.bounds.size;
    CGPoint point = CGPointMake(MIN(screen.width, screen.height) * IOHIDEventGetFloatValue(finger, kPWHIDFieldX),
                                MAX(screen.width, screen.height) * IOHIDEventGetFloatValue(finger, kPWHIDFieldY));
    CFIndex identity = IOHIDEventGetIntegerValue(finger, kPWHIDFieldIdentity);
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    int index = PWFindFinger(identity);

    if (IOHIDEventGetIntegerValue(finger, kPWHIDFieldTouch)) {
        if (index >= 0) PWRemoveFinger(index);
        for (int i = sFingerCount - 1; i >= 0; i--) {
            if (now - sFingers[i].time > kPWStuckFingerAge) PWRemoveFinger(i);
        }

        if (sFingerCount == 0) {
            sGestureValid = true;
            sGestureStart = now;
            sGestureFingers = 0;
            sGestureSum = CGPointZero;
        }
        sGestureFingers++;
        sGestureSum.x += point.x;
        sGestureSum.y += point.y;
        if (sGestureFingers > 2 || now - sGestureStart > kPWFingersTogether || PWPointIsInMenu(point)) {
            sGestureValid = false;
        }
        if (sFingerCount < kPWMaxFingers) {
            sFingers[sFingerCount++] = (PWFinger){identity, point, now};
        } else {
            sGestureValid = false;
        }
        return;
    }

    if (index < 0) return;
    if (hypot(point.x - sFingers[index].down.x, point.y - sFingers[index].down.y) > kPWTapMaxMovement) {
        sGestureValid = false;
    }
    PWRemoveFinger(index);
    if (sFingerCount > 0) return;

    if (sGestureValid && sGestureFingers == 2 && now - sGestureStart < kPWTapMaxDuration) {
        PWTwoFingerTapEnded(sGestureStart, now,
                            CGPointMake(sGestureSum.x / 2.0, sGestureSum.y / 2.0));
    } else {
        sLastTapEnd = 0;
    }
    sGestureValid = false;
}

// The HUD's hitTest passes touches outside the menu through to the game, so UIKit never sees them.
static void PWHIDMonitorCallback(void *target, void *refcon, IOHIDServiceRef service, IOHIDEventRef event)
{
    if (IOHIDEventGetType(event) != kPWHIDTypeDigitizer) return;

    CFArrayRef children = IOHIDEventGetChildren(event);
    CFIndex count = children ? CFArrayGetCount(children) : 0;
    if (count == 0) {
        PWHandleFinger(event);
        return;
    }
    for (CFIndex i = 0; i < count; i++) {
        PWHandleFinger((IOHIDEventRef)CFArrayGetValueAtIndex(children, i));
    }
}

extern "C" void MoggHudRun(void)
{
    @autoreleasepool
    {
        // Double fork: detach the overlay from the host app. Killing the host
        // from the app switcher does not affect the re-parented daemon.
        pid_t daemonizeFork = fork();
        if (daemonizeFork > 0) {
            _exit(0);
        }
        if (daemonizeFork == 0) {
            setsid();
            signal(SIGHUP, SIG_IGN);
            signal(SIGTERM, SIG_IGN);
        }

        pid_t pid = getpid();

        NSString *pidString = [NSString stringWithFormat:@"%d", pid];
        [pidString writeToFile:ROOT_PATH_NS(PID_PATH)
                    atomically:YES
                      encoding:NSUTF8StringEncoding
                         error:nil];

        [UIScreen initialize];
        CFRunLoopGetCurrent();

        GSInitialize();
        BKSDisplayServicesStart();
        UIApplicationInitialize();

        UIApplicationInstantiateSingleton(objc_getClass("MVMainApplication"));
        static id<UIApplicationDelegate> appDelegate = [[objc_getClass("MVMainAppDelegate") alloc] init];
        [UIApplication.sharedApplication setDelegate:appDelegate];
        [UIApplication.sharedApplication _accessibilityInit];

        [NSRunLoop currentRunLoop];
        BKSHIDEventRegisterEventCallback(_HUDEventCallback);

        static IOHIDEventSystemClientRef hidMonitor = NULL;
        if (!hidMonitor) {
            hidMonitor = IOHIDEventSystemClientCreateWithType(kCFAllocatorDefault, 1, NULL);
            if (hidMonitor) {
                IOHIDEventSystemClientScheduleWithRunLoop(hidMonitor, CFRunLoopGetMain(), kCFRunLoopCommonModes);
                IOHIDEventSystemClientRegisterEventCallback(hidMonitor, PWHIDMonitorCallback, NULL, NULL);
            }
        }

        if (@available(iOS 15.0, *)) {
            GSEventInitialize(0);
            GSEventPushRunLoopMode(kCFRunLoopDefaultMode);
        }

        [UIApplication.sharedApplication __completeAndRunAsPlugin];

        static int _springboardBootToken;
        notify_register_dispatch("SBSpringBoardDidLaunchNotification", &_springboardBootToken, dispatch_get_main_queue(), ^(int token) {
            notify_cancel(token);

            notify_post(NOTIFY_DESTROY_HUD);

            BGSetRunning(YES);

            kill(pid, SIGKILL);
        });

        CFRunLoopRun();
    }
}
