// InternalEntry.mm — in-process entry for the sideloaded build.
// Loaded into Standoff2 via LC_LOAD_DYLIB; creates the overlay window
// inside the game process and drives the ESP view from backup sources.

#import <UIKit/UIKit.h>
#import <dispatch/dispatch.h>

#import "esp.h"
#import "tt.h"
#import "HUDHelper.h"

extern void PWInstallBypass(void);

@interface PWContainerController : UIViewController
@property (nonatomic, strong) UIView *contentView;
@end

@implementation PWContainerController

- (instancetype)init
{
    self = [super init];
    if (self) {
        CGRect screen = [UIScreen mainScreen].bounds;
        CGFloat w = MAX(screen.size.width, screen.size.height);
        CGFloat h = MIN(screen.size.width, screen.size.height);
        self.contentView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, h)];
        self.contentView.backgroundColor = [UIColor clearColor];
        self.contentView.transform = CGAffineTransformMakeRotation(M_PI_2);
        self.contentView.center = CGPointMake(screen.size.width / 2.0, screen.size.height / 2.0);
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
    CGRect screen = [UIScreen mainScreen].bounds;
    self.contentView.center = CGPointMake(screen.size.width / 2.0, screen.size.height / 2.0);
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

static UIWindow *gPWWindow = nil;
static PWContainerController *gPWRoot = nil;
static ESP_View *gPWESP = nil;

BOOL IsHUDEnabled(void)
{
    return (gPWWindow && !gPWWindow.hidden) ? YES : NO;
}

void SetHUDEnabled(BOOL isEnabled)
{
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!gPWWindow) return;
        gPWWindow.hidden = isEnabled ? NO : YES;
        if (isEnabled) {
            [gPWWindow makeKeyAndVisible];
        }
    });
}

static void PWDisableWrites(void)
{
    aimbot_enabled = false;
    aimbot_triggerbot = false;
    aimbot_knife_bot = false;
    aimbot_fov_visible = false;
    esp_inf_ammo = false;
    esp_no_spread = false;
    esp_air_jump = false;
    esp_fast_knife = false;
    esp_bunny_hop = false;
    esp_wallshot = false;
    esp_fire_rate = false;
    viewmodel_enabled = false;
}

__attribute__((constructor)) static void PWInternalInit(void)
{
    PWInstallBypass();

    dispatch_async(dispatch_get_main_queue(), ^{
        PWDisableWrites();

        PWContainerController *root = [[PWContainerController alloc] init];
        gPWRoot = root;

        ESP_View *esp = [[ESP_View alloc] initWithFrame:root.contentView.bounds];
        esp.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        esp.userInteractionEnabled = YES;
        [root.contentView addSubview:esp];
        gPWESP = esp;

        UIWindowScene *scene = nil;
        for (UIScene *candidate in [UIApplication sharedApplication].connectedScenes) {
            if ([candidate isKindOfClass:[UIWindowScene class]]) {
                scene = (UIWindowScene *)candidate;
                break;
            }
        }

        UIWindow *window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
        if (scene) {
            window.windowScene = scene;
        }
        window.backgroundColor = [UIColor clearColor];
        window.windowLevel = UIWindowLevelAlert + 1000;
        window.rootViewController = root;
        gPWWindow = window;

        [root.view setNeedsLayout];
        [root.view layoutIfNeeded];
        esp.frame = root.contentView.bounds;

        [window setHidden:NO];
        [window makeKeyAndVisible];
    });
}
