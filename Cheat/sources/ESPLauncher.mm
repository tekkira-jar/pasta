// ESPLauncher — in-process оверлей ESP (RenderSurfaceView из esp.mm).
// Отдельного процесса, posix_spawn, fork и pid-файла нет: окно живёт
// в хост-приложении MoggVPN, тапы проходят сквозь него везде, кроме меню.

#import "ESPLauncher.h"
#import "esp.h"

// Поиск ESP-вьюхи по иерархии окон и проверка точки на меню —
// та же логика, что была в оригинальном HUDApp.mm, только panelView
// вместо menuView (имена классов в этой версии esp.mm переименованы).
static ESP_View *ESpFindESPView(UIView *root) {
    if ([root isKindOfClass:[ESP_View class]]) return (ESP_View *)root;
    for (UIView *sub in root.subviews) {
        ESP_View *found = ESpFindESPView(sub);
        if (found) return found;
    }
    return nil;
}

bool PWPointIsInMenu(CGPoint point) {
    ESP_View *esp = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        esp = ESpFindESPView(w);
        if (esp) break;
    }
    MenuView *menu = esp.panelView;
    if (!menu || menu.hidden) return false;
    CGPoint p = [menu convertPoint:point fromView:nil];
    return [menu pointInside:p withEvent:nil];
}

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
static ESP_View *_espView;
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
        if (!scene) return;

        ESPContainerViewController *container = [[ESPContainerViewController alloc] init];
        ESP_View *espView = [[ESP_View alloc] initWithFrame:container.contentView.bounds];
        espView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [container.contentView addSubview:espView];
        espView.userInteractionEnabled = YES;
        espView.frame = container.contentView.bounds;
        _espView = espView;

        _espWindow = [[ESPPassthroughWindow alloc] initWithWindowScene:scene];
        _espWindow.frame = scene.screen.bounds;
        _espWindow.windowLevel = 10000010.0;
        _espWindow.backgroundColor = [UIColor clearColor];
        _espWindow.rootViewController = container;
        _espWindow.hidden = NO;

        _espActive = YES;
    });
}

+ (void)stopESP {
    dispatch_async(dispatch_get_main_queue(), ^{
        // stopRendering обязателен: displayLink держит вьюху, без инвалидации
        // цикл удержания не разорвётся и dealloc не вызовется.
        [_espView stopRendering];
        _espWindow.hidden = YES;
        _espWindow.rootViewController = nil;
        _espWindow = nil;
        _espView = nil;
        _espActive = NO;
    });
}

@end
