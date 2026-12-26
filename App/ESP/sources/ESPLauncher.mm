// ESPLauncher — адаптация запуска ESP из бэкапа PastaWare под VPN-приложение.
//
// В оригинале HUD жил в отдельном процессе: лоадер спавнил себя же с
// аргументом -hud (HUDHelper.mm, persona root), а HUDMainApplicationDelegate
// регистрировал окно через SBSAccessibilityWindowHostingController, чтобы
// оверлей рисовался поверх игры.
//
// В MoggVPN отдельного процесса нет: кнопка «Пинг» в UI вызывает
// +launchOnPingTest, и ESP_View из drawing_view/esp.mm поднимается в
// passthrough-окне внутри этого же приложения. Сама логика ESP
// (esp.mm/tt.mm/cfg.mm/hfs.mm, чтение памяти helpers/pid.mm, unity_api)
// не изменена. Окно выше обычного, но тапы проходят сквозь него везде,
// кроме меню ESP (ESP_View.hitTest и PWPointIsInMenu из esp.mm).
// Попытка регистрации окна в SpringBoard сохранена как необязательная:
// если класса SBSAccessibilityWindowHostingController в процессе нет
// (обычная песочница), она молча пропускается.

#import "ESPLauncher.h"
#import "esp.h"

#include <notify.h>
#include <objc/runtime.h>

bool PWPointIsInMenu(CGPoint point);

@interface UIWindow (ESPPrivate)
- (unsigned int)_contextId;
@end

@interface ESPPassthroughWindow : UIWindow
@end

@implementation ESPPassthroughWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (PWPointIsInMenu(point)) {
        return [super hitTest:point withEvent:event];
    }
    return nil;
}
@end

@interface ESPContainerViewController : UIViewController
@property (nonatomic, strong) UIView *contentView;
@end

@implementation ESPContainerViewController

- (instancetype)init {
    self = [super init];
    if (self) {
        CGRect screenBounds = [UIScreen mainScreen].bounds;
        CGRect landscapeBounds = CGRectMake(0, 0,
                                            MAX(screenBounds.size.width, screenBounds.size.height),
                                            MIN(screenBounds.size.width, screenBounds.size.height));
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

static UIWindow *_espWindow;
static BOOL _espActive;

@implementation ESPLauncher

+ (BOOL)isActive {
    return _espActive;
}

+ (void)launchOnPingTest {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (_espActive) return;

        UIWindowScene *scene = nil;
        for (UIScene *candidate in [UIApplication sharedApplication].connectedScenes) {
            if ([candidate isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *ws = (UIWindowScene *)candidate;
                if (ws.activationState == UISceneActivationStateForegroundActive ||
                    ws.activationState == UISceneActivationStateForegroundInactive) {
                    scene = ws;
                    break;
                }
            }
        }
        if (!scene && [UIApplication sharedApplication].connectedScenes.count > 0) {
            scene = (UIWindowScene *)[UIApplication sharedApplication].connectedScenes.anyObject;
        }
        if (!scene || ![scene isKindOfClass:[UIWindowScene class]]) return;

        ESPContainerViewController *container = [[ESPContainerViewController alloc] init];
        ESP_View *espView = [[ESP_View alloc] initWithFrame:container.contentView.bounds];
        espView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [container.contentView addSubview:espView];
        espView.userInteractionEnabled = YES;
        espView.frame = container.contentView.bounds;

        _espWindow = [[ESPPassthroughWindow alloc] initWithWindowScene:scene];
        _espWindow.frame = scene.screen.bounds;
        _espWindow.windowLevel = UIWindowLevelStatusBar + 500.0;
        _espWindow.backgroundColor = [UIColor clearColor];
        _espWindow.rootViewController = container;
        _espWindow.hidden = NO;

        [ESPLauncher tryRegisterWithSpringBoard:_espWindow];
        _espActive = YES;
    });
}

+ (void)stopESP {
    dispatch_async(dispatch_get_main_queue(), ^{
        _espWindow.hidden = YES;
        _espWindow.rootViewController = nil;
        _espWindow = nil;
        _espActive = NO;
        notify_post("dev.metaware.external.destroyHUD");
    });
}

+ (void)tryRegisterWithSpringBoard:(UIWindow *)window {
    Class hostingClass = objc_getClass("SBSAccessibilityWindowHostingController");
    if (!hostingClass) return;
    if (![window respondsToSelector:NSSelectorFromString(@"_contextId")]) return;

    id controller = [[hostingClass alloc] init];
    unsigned int contextId = [window _contextId];
    double windowLevel = [window windowLevel];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:"v@:Id"];
    if (!signature) return;
    NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
    [invocation setTarget:controller];
    [invocation setSelector:NSSelectorFromString(@"registerWindowWithContextID:atLevel:")];
    [invocation setArgument:&contextId atIndex:2];
    [invocation setArgument:&windowLevel atIndex:3];
    [invocation invoke];
#pragma clang diagnostic pop
}

@end
