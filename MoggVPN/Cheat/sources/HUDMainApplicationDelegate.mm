#import <UIKit/UIKit.h>
#import <objc/runtime.h>

#import "HUDMainApplicationDelegate.h"
#import "TSEventFetcher.h"
#import "HUDMainWindow.h"
#import "MoggBridge.h"

#import "SBSAccessibilityWindowHostingController.h"
#import "UIWindow+Private.h"

#import "../drawing_view/esp.h"
#import "UIView+SecureView.h"

@interface MVContainerController : UIViewController
@property (nonatomic, strong) UIView *contentView;
@end

@implementation MVContainerController

- (instancetype)init {
    self = [super init];
    if (self) {
        CGRect screenBounds = [UIScreen mainScreen].bounds;
        CGRect landscapeBounds = CGRectMake(0, 0, MAX(screenBounds.size.width, screenBounds.size.height), MIN(screenBounds.size.width, screenBounds.size.height));

        self.contentView = [[UIView alloc] initWithFrame:landscapeBounds];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.contentView.transform = CGAffineTransformMakeRotation(M_PI_2);
        self.contentView.center = CGPointMake(screenBounds.size.width / 2, screenBounds.size.height / 2);
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    if (self.contentView) {
        [self.view addSubview:self.contentView];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect screenBounds = [UIScreen mainScreen].bounds;
    self.contentView.center = CGPointMake(screenBounds.size.width / 2, screenBounds.size.height / 2);
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskLandscape;
}

- (BOOL)shouldAutorotate {
    return NO;
}
@end

@interface MVMainAppDelegate ()
@property (nonatomic, strong) MVContainerController *container;
@property (nonatomic, strong) RenderSurfaceView *espView;
- (void)setupScene:(UIWindowScene *)scene;
- (void)teardownScene;
@end

@interface MVSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation MVSceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    if ([scene isKindOfClass:[UIWindowScene class]]) {
        MVMainAppDelegate *delegate = (MVMainAppDelegate *)[UIApplication sharedApplication].delegate;
        if ([delegate respondsToSelector:@selector(setupScene:)]) {
            [delegate setupScene:(UIWindowScene *)scene];
        }
    }
}
@end

#pragma mark - MVMainAppDelegate

@implementation MVMainAppDelegate {
    SBSAccessibilityWindowHostingController *_windowHostingController;
    BOOL _readyState;
}

- (instancetype)init
{
    if (self = [super init])
    {
    }
    return self;
}

- (UIInterfaceOrientation)currentInterfaceOrientation {
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *ws = (UIWindowScene *)scene;
                if (ws.activationState == UISceneActivationStateForegroundActive ||
                    ws.activationState == UISceneActivationStateForegroundInactive) {
                    return ws.interfaceOrientation;
                }
            }
        }
    }

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    UIInterfaceOrientation sb = [UIApplication sharedApplication].statusBarOrientation;
#pragma clang diagnostic pop
    if (sb != UIInterfaceOrientationUnknown) {
        return sb;
    }

    UIDeviceOrientation dev = [UIDevice currentDevice].orientation;
    if (UIDeviceOrientationIsLandscape(dev)) {
        return (dev == UIDeviceOrientationLandscapeLeft) ? UIInterfaceOrientationLandscapeRight : UIInterfaceOrientationLandscapeLeft;
    }
    return UIInterfaceOrientationLandscapeRight;
}

- (void)setupScene:(UIWindowScene *)scene
{
    if (_readyState) return;
    _readyState = YES;

    MVContainerController *container = [[MVContainerController alloc] init];
    self.container = container;

    RenderSurfaceView *espView = [[RenderSurfaceView alloc] initWithFrame:container.contentView.bounds];
    espView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [container.contentView addSubview:espView];
    espView.userInteractionEnabled = YES;
    self.espView = espView;

    MVWindow *window = [[MVWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    if (scene) {
        [window setWindowScene:scene];
    }
    [window setRootViewController:container];
    [window setWindowLevel:10000010.0];
    [window setHidden:NO];
    [window makeKeyAndVisible];
    self.window = window;
    [MVEventBridge mvStart];

    [container.view setNeedsLayout];
    [container.view layoutIfNeeded];

    espView.frame = container.contentView.bounds;

    _windowHostingController = [[objc_getClass("SBSAccessibilityWindowHostingController") alloc] init];
    unsigned int _contextId = [self.window _contextId];
    double windowLevel = [self.window windowLevel];

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:"v@:Id"];
    NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
    [invocation setTarget:_windowHostingController];
    [invocation setSelector:NSSelectorFromString(@"registerWindowWithContextID:atLevel:")];
    [invocation setArgument:&_contextId atIndex:2];
    [invocation setArgument:&windowLevel atIndex:3];
    [invocation invoke];
#pragma clang diagnostic pop
}

- (void)teardownScene
{
    if (self.espView) {
        [self.espView stopRendering];
        self.espView = nil;
    }
    self.container = nil;

    UIWindow *oldWindow = self.window;
    if (oldWindow) {
        [oldWindow setHidden:YES];
        [oldWindow resignKeyWindow];
        oldWindow.rootViewController = nil;
        self.window = nil;

        for (UIWindow *window in [UIApplication sharedApplication].windows) {
            if (window != oldWindow && !window.hidden) {
                [window makeKeyAndVisible];
                break;
            }
        }
    }

    _windowHostingController = nil;
    _readyState = NO;
}

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options API_AVAILABLE(ios(13.0))
{
    UISceneConfiguration *configuration = [[UISceneConfiguration alloc] initWithName:@"Default" sessionRole:connectingSceneSession.role];
    configuration.delegateClass = [MVSceneDelegate class];
    return configuration;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary <UIApplicationLaunchOptionsKey, id> *)launchOptions
{
    if ([NSBundle.mainBundle objectForInfoDictionaryKey:@"UIApplicationSceneManifest"] == nil) {
        [self setupScene:nil];
    } else {
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            MVMainAppDelegate *strongSelf = weakSelf;
            if (strongSelf && !strongSelf->_readyState) {
                [strongSelf setupScene:nil];
            }
        });
    }
    return YES;
}

@end

#pragma mark - In-process overlay

static MVMainAppDelegate *sInProcessHudDelegate = nil;

static UIWindowScene *MVHudFindWindowScene(void)
{
    UIWindowScene *fallback = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *windowScene = (UIWindowScene *)scene;
        if (windowScene.activationState == UISceneActivationStateForegroundActive) {
            return windowScene;
        }
        if (!fallback) {
            fallback = windowScene;
        }
    }

    if (!fallback) {
        id<UIApplicationDelegate> appDelegate = [UIApplication sharedApplication].delegate;
        if ([appDelegate respondsToSelector:@selector(window)]) {
            UIWindow *hostWindow = [(id)appDelegate window];
            if ([hostWindow isKindOfClass:[UIWindow class]]) {
                fallback = hostWindow.windowScene;
            }
        }
    }
    return fallback;
}

bool MVHudAttach(void)
{
    if (![NSThread isMainThread]) {
        __block bool result = false;
        dispatch_sync(dispatch_get_main_queue(), ^{
            result = MVHudAttach();
        });
        return result;
    }

    if (sInProcessHudDelegate && sInProcessHudDelegate.window) {
        return true;
    }

    UIWindowScene *scene = MVHudFindWindowScene();
    if (!scene) return false;

    MVMainAppDelegate *delegate = [[MVMainAppDelegate alloc] init];
    [delegate setupScene:scene];
    if (!delegate.window) return false;

    sInProcessHudDelegate = delegate;
    return true;
}

bool MVHudAttached(void)
{
    if (![NSThread isMainThread]) {
        __block bool result = false;
        dispatch_sync(dispatch_get_main_queue(), ^{
            result = MVHudAttached();
        });
        return result;
    }
    return sInProcessHudDelegate != nil &&
           sInProcessHudDelegate.window != nil &&
           !sInProcessHudDelegate.window.isHidden;
}

void MVHudDetach(void)
{
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            MVHudDetach();
        });
        return;
    }

    MVMainAppDelegate *delegate = sInProcessHudDelegate;
    sInProcessHudDelegate = nil;
    [delegate teardownScene];
}
