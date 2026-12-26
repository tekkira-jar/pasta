
// ================================================================================
// Telegram: @imguisource_bot | Join ImGui Source (t.me/ImGui_Source_FIXNEY) & shit src 🧨 (t.me/il2cpp_src)
// ================================================================================

#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../helpers/Vector3.h"
#import "../helpers/pid.h"
#import "../unity_api/unity.h"

struct ESPBox {
    Vector3 pos;
    CGFloat width;
    CGFloat height;
};

@interface RenderPanelView : UIView
- (instancetype)initWithFrame:(CGRect)frame;
- (void)handlePan:(UIPanGestureRecognizer *)gesture;
- (void)centerPanel;
@end

@interface RenderSurfaceView : UIView

@property (nonatomic, strong) RenderPanelView *panelView;

- (instancetype)initWithFrame:(CGRect)frame;
- (void)tickA;
- (void)stopRendering;
@end

// Оригинальные имена из калькуляторного бэкапа: делегат HUD и HUDApp
// используют ESP_View/MenuView, реализация живёт под новыми именами.
typedef RenderPanelView MenuView;
typedef RenderSurfaceView ESP_View;
