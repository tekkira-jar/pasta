// HUDMainApplicationDelegate.mm
// MoggVPN

#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <notify.h>
#import <objc/runtime.h>
#import <objc/message.h>

#import "HUDMainApplicationDelegate.h"
#import "HUDHelper.h"
#import "TSEventFetcher.h"
#import "HUDMainWindow.h"
#import "SBSAccessibilityWindowHostingController.h"
#import "UIWindow+Private.h"
#import "UIView+SecureView.h"
#include "obfusheader.h"

#import "../drawing_view/esp.h"
#import "../drawing_view/tt.h"

@interface MVContainerController : UIViewController
@property (nonatomic, strong) UIView *contentView;
@end

@implementation MVContainerController

- (instancetype)init
{
    self = [super init];
    if (self) {
        CGRect screen = [UIScreen mainScreen].bounds;
        CGFloat shortSide = MIN(screen.size.width, screen.size.height);
        CGFloat longSide = MAX(screen.size.width, screen.size.height);
        CGRect landscape = CGRectMake(0, 0, longSide, shortSide);

        self.contentView = [[UIView alloc] initWithFrame:landscape];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.contentView.transform = CGAffineTransformMakeRotation(M_PI_2);
        self.contentView.center = CGPointMake(shortSide / 2.0, longSide / 2.0);
    }
    return self;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    if (self.contentView) {
        [self.view addSubview:self.contentView];
    }
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];

    CGFloat shortSide = MIN(self.view.bounds.size.width, self.view.bounds.size.height);
    CGFloat longSide = MAX(self.view.bounds.size.width, self.view.bounds.size.height);

    self.contentView.transform = CGAffineTransformIdentity;
    self.contentView.bounds = CGRectMake(0, 0, longSide, shortSide);
    self.contentView.center = CGPointMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds));
    self.contentView.transform = CGAffineTransformMakeRotation(M_PI_2);
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations
{
    return UIInterfaceOrientationMaskLandscape;
}

- (BOOL)shouldAutorotate
{
    return NO;
}

@end

@interface MVMainAppDelegate ()
@property (nonatomic, strong) MVContainerController *container;
@property (nonatomic, strong) RenderSurfaceView *espView;
@property (nonatomic, strong) id windowHostingController;
@property (nonatomic, assign) BOOL registered;
@property (nonatomic, strong) NSTimer *readyTimer;
@end

@implementation MVMainAppDelegate

- (void)setupScene:(UIWindowScene *)scene
{
    if (self.window) return;

    MVContainerController *container = [[MVContainerController alloc] init];
    self.container = container;

    RenderSurfaceView *espView = [[RenderSurfaceView alloc] initWithFrame:container.contentView.bounds];
    espView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    espView.userInteractionEnabled = YES;
    [container.contentView addSubview:espView];
    self.espView = espView;

    CGRect screen = [UIScreen mainScreen].bounds;
    CGRect windowFrame = CGRectMake(0, 0, MIN(screen.size.width, screen.size.height),
                                    MAX(screen.size.width, screen.size.height));
    MVWindow *window = [[MVWindow alloc] initWithFrame:windowFrame];
    if (scene) {
        [window setWindowScene:scene];
    }
    window.backgroundColor = [UIColor clearColor];
    [window setRootViewController:container];
    [window setWindowLevel:10000100.0];
    [window setHidden:NO];
    [window makeKeyAndVisible];
    self.window = window;

    [container.view setNeedsLayout];
    [container.view layoutIfNeeded];
    espView.frame = container.contentView.bounds;

    [MVEventBridge mvStart];

    dlopen(@(OBF("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices")).UTF8String, RTLD_NOW);
    Class hostClass = objc_getClass(OBF("SBSAccessibilityWindowHostingController"));
    if (hostClass) {
        id host = ((id (*)(id, SEL))objc_msgSend)((id)hostClass, sel_registerName("alloc"));
        host = ((id (*)(id, SEL))objc_msgSend)(host, sel_registerName("init"));
        self.windowHostingController = host;
        [self registerWindow];
    }

    [self.readyTimer invalidate];
    __weak typeof(self) readySelf = self;
    self.readyTimer = [NSTimer scheduledTimerWithTimeInterval:5.0 repeats:YES block:^(NSTimer *timer) {
        MVMainAppDelegate *strongSelf = readySelf;
        if (!strongSelf || !strongSelf.window) {
            [timer invalidate];
            return;
        }
        if (!strongSelf.registered) {
            [strongSelf registerWindow];
        }
        if (strongSelf.registered) {
            notify_post(NOTIFY_READY_HUD);
        }
    }];

    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        MVMainAppDelegate *strongSelf = weakSelf;
        if (!strongSelf || !strongSelf.window) return;

        if (!strongSelf.registered) {
            [strongSelf registerWindow];
        }
        [strongSelf.window setWindowLevel:10000100.0];
        [strongSelf.window setHidden:NO];
        [strongSelf.window makeKeyAndVisible];
        [strongSelf.container.view setNeedsLayout];
        [strongSelf.container.view layoutIfNeeded];
        strongSelf.espView.frame = strongSelf.container.contentView.bounds;
        [strongSelf.espView setNeedsLayout];
        if (strongSelf.registered) {
            notify_post(NOTIFY_READY_HUD);
        }
    });
}

- (void)registerWindow
{
    if (self.registered || !self.windowHostingController || !self.window) return;

    unsigned int contextID = [self.window _contextId];
    if (contextID == 0) {
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.20 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            MVMainAppDelegate *strongSelf = weakSelf;
            if (strongSelf && !strongSelf.registered) {
                [strongSelf registerWindow];
            }
        });
        return;
    }

    SEL registerSelector = NSSelectorFromString(@(OBF("registerWindowWithContextID:atLevel:")));
    if ([self.windowHostingController respondsToSelector:registerSelector]) {
        double level = [self.window windowLevel];
        ((void (*)(id, SEL, unsigned int, double))objc_msgSend)(self.windowHostingController,
                                                                registerSelector,
                                                                contextID,
                                                                level);
        self.registered = YES;
        notify_post(NOTIFY_READY_HUD);
    }
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary<UIApplicationLaunchOptionsKey, id> *)launchOptions
{
    // The overlay runs as a standalone plugin process without a scene manifest.
    [self setupScene:nil];
    return YES;
}

@end
