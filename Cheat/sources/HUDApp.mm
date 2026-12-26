// HUDApp.mm
// MoggVPN

#import <notify.h>
#import <signal.h>
#import <unistd.h>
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

static NSString *MVDeviceModel(void)
{
    struct utsname systemInfo;
    uname(&systemInfo);
    return [NSString stringWithCString:systemInfo.machine encoding:NSUTF8StringEncoding];
}

static void MVHIDEventCallback(void *target, void *refcon, IOHIDServiceRef service, IOHIDEventRef event)
{
    static UIApplication *app = [UIApplication sharedApplication];

    if (@available(iOS 15.1, *)) {}
    else {
        ((void(*)(id, SEL, IOHIDEventRef))objc_msgSend)(app, sel_registerName(OBF("_enqueueHIDEvent:")), event);
    }

    static NSOperatingSystemVersion version = [[NSProcessInfo processInfo] operatingSystemVersion];
    BOOL useAXEvent = YES;
    if (version.majorVersion == 15 && version.minorVersion == 0 && version.patchVersion == 0) {
        NSString *deviceModel = MVDeviceModel();
        if (![deviceModel hasPrefix:@"iPhone13,"] && ![deviceModel hasPrefix:@"iPhone14,"]) {
            useAXEvent = NO;
        }
    }
    if (@available(iOS 15.0, *)) {} else { useAXEvent = NO; }
    if (!useAXEvent) return;

    static Class AXEventRepresentationCls = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        [[NSBundle bundleWithPath:@(OBF("/System/Library/PrivateFrameworks/AccessibilityUtilities.framework"))] load];
        AXEventRepresentationCls = objc_getClass(OBF("AXEventRepresentation"));
    });

    AXEventRepresentation *rep = [AXEventRepresentationCls representationWithHIDEvent:event
                                                                    hidStreamIdentifier:@(OBF("UIApplicationEvents"))];
    dispatch_async(dispatch_get_main_queue(), ^(void) {
        UIWindow *window = [[app windows] firstObject];
        if (!window) return;

        UIView *view = [window hitTest:[rep location] withEvent:nil];

        UITouchPhase phase = UITouchPhaseEnded;
        if ([rep isTouchDown]) {
            phase = UITouchPhaseBegan;
        } else if ([rep isMove]) {
            phase = UITouchPhaseMoved;
        } else if ([rep isCancel]) {
            phase = UITouchPhaseCancelled;
        } else if ([rep isLift] || [rep isInRange] || [rep isInRangeLift]) {
            phase = UITouchPhaseEnded;
        }

        id hand = [rep valueForKey:@(OBF("handInfo"))];
        NSArray *paths = [hand valueForKey:@(OBF("paths"))];
        NSInteger pointerId = [[[paths firstObject] valueForKey:@(OBF("pathIdentity"))] integerValue];
        if (pointerId > 0) {
            [MVEventBridge mvSend:MIN(MAX(pointerId, 1), 98)
                               at:[rep location]
                            phase:phase
                              win:window
                             view:view];
        }
    });
}

// Метки этапов инициализации воркера: хост-приложение слушает
// "net.session.wstage" и показывает последний этап в диагностике —
// если воркер умирает на старте, видно, на каком именно вызове.
static void MVWorkerStage(int stage) {
    static int stageToken = 0;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        notify_register_check("net.session.wstage", &stageToken);
    });
    notify_set_state(stageToken, (uint64_t)stage);
}

extern "C" void MoggHudRun(void)
{
    @autoreleasepool {
        signal(SIGHUP, SIG_IGN);

        MVWorkerStage(1);
        [UIScreen initialize];
        CFRunLoopGetCurrent();

        MVWorkerStage(2);
        GSInitialize(CFRunLoopGetCurrent());
        MVWorkerStage(3);
        BKSDisplayServicesStart();
        MVWorkerStage(4);
        UIApplicationInitialize();

        MVWorkerStage(5);
        UIApplicationInstantiateSingleton(objc_getClass(OBF("MVMainApplication")));
        static id<UIApplicationDelegate> appDelegate = [[objc_getClass(OBF("MVMainAppDelegate")) alloc] init];
        [UIApplication.sharedApplication setDelegate:appDelegate];
        [UIApplication.sharedApplication _accessibilityInit];

        MVWorkerStage(6);
        [NSRunLoop currentRunLoop];
        BKSHIDEventRegisterEventCallback(MVHIDEventCallback);

        MVWorkerStage(7);
        if (@available(iOS 15.0, *)) {
            GSEventInitialize(0);
            GSEventPushRunLoopMode(kCFRunLoopDefaultMode);
        }

        MVWorkerStage(8);
        [UIApplication.sharedApplication __completeAndRunAsPlugin];
        MVWorkerStage(9);

        static int respawnToken;
        notify_register_dispatch("SBSpringBoardDidLaunchNotification", &respawnToken, dispatch_get_main_queue(), ^(int token) {
            notify_cancel(token);
            MoggHudStart();
            _exit(0);
        });

        CFRunLoopRun();
    }
}
