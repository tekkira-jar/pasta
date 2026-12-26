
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

#import "HUDHelper.h"
#import "TSEventFetcher.h"
#import "BackboardServices.h"
#import "AXEventRepresentation.h"
#import "UIApplication+Private.h"
#import "../drawing_view/esp.h"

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
        [app _enqueueHIDEvent:event];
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

                NSInteger pointerId = [[[[rep handInfo] paths] firstObject] pathIdentity];
                if (pointerId > 0)
                    [TSEventFetcher receiveAXEventID:MIN(MAX(pointerId, 1), 98) atGlobalCoordinate:[rep location] withTouchPhase:phase inWindow:keyWindow onView:keyView];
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
        [[NSNotificationCenter defaultCenter] postNotificationName:@"PWToggleMenuVisibility" object:nil];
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

// Menu hit-test used by the HUD touch callback below (перенесено из
// оригинального esp.mm: в удалённой версии esp.mm этой функции нет).
static ESP_View *PWFindESPView(UIView *root) {
    if ([root isKindOfClass:[ESP_View class]]) return (ESP_View *)root;
    for (UIView *sub in root.subviews) {
        ESP_View *found = PWFindESPView(sub);
        if (found) return found;
    }
    return nil;
}

bool PWPointIsInMenu(CGPoint point) {
    ESP_View *esp = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        esp = PWFindESPView(w);
        if (esp) break;
    }
    MenuView *menu = esp.panelView;
    if (!menu || menu.hidden) return false;
    CGPoint p = [menu convertPoint:point fromView:nil];
    return [menu pointInside:p withEvent:nil];
}

// Адаптация под Swift-entry приложения: вместо C-main ветка "-hud"
// вызывается из Launcher.swift, тело — оригинальный бутстрап калькулятора 1:1.
extern "C" void MoggHudRun(void)
{
    @autoreleasepool
    {
        {
            // Двойной форк: HUD отрывается от лоадера. Убиение Калькулятора
            // из многозадачности сносит всё дерево его процессов, а демон
            // после перепривязки к launchd вне этого дерева и продолжает
            // работать. Остановка — только Unload (pid-файл + SIGKILL).
            // Диагностика: pid-файл пишем ДО форка — если в хосте он так и
            // не появился, воркер умер ещё до входа в MoggHudRun (dyld/main).
            {
                NSString *earlyPid = [NSString stringWithFormat:@"%d", getpid()];
                [earlyPid writeToFile:ROOT_PATH_NS(PID_PATH)
                           atomically:YES
                             encoding:NSUTF8StringEncoding
                                error:nil];
            }
            pid_t daemonizeFork = fork();
            if (daemonizeFork > 0) {
                _exit(0); // промежуточный родитель: лоадер с SIG_IGN его репит
            }
            if (daemonizeFork == 0) {
                setsid();
                signal(SIGHUP, SIG_IGN);
                signal(SIGTERM, SIG_IGN);
                // pid-файл ниже пишет уже демон: getpid() — его пид.
            }
            // fork не удался: продолжаем инпроцессно, как раньше.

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

            UIApplicationInstantiateSingleton(objc_getClass("HUDMainApplication"));
            static id<UIApplicationDelegate> appDelegate = [[objc_getClass("HUDMainApplicationDelegate") alloc] init];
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

                // Re-enable HUD after SpringBoard is launched.
                SetHUDEnabled(YES);

                // Exit the current instance of HUD.
                kill(pid, SIGKILL);
            });

            CFRunLoopRun();
            return;
        }
    }
}
