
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

@interface StreamPanelView : UIView
- (instancetype)initWithFrame:(CGRect)frame;
- (void)handlePan:(UIPanGestureRecognizer *)gesture;
- (void)centerPanel;
@end

@interface StreamSurfaceView : UIView

@property (nonatomic, strong) StreamPanelView *panelView;

- (instancetype)initWithFrame:(CGRect)frame;
- (void)tickA;
- (void)stopRendering;
@end

// Оригинальные имена из калькуляторного бэкапа: делегат Overlay и OverlayApp
// используют StreamSurfaceView/StreamPanelView, реализация живёт под новыми именами.
