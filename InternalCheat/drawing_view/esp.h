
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

@interface MenuView : UIView
- (instancetype)initWithFrame:(CGRect)frame;
- (void)handlePan:(UIPanGestureRecognizer *)gesture;
- (void)centerMenu;
- (void)ltStyleStrokes:(NSArray<CAShapeLayer *> *)strokes boxFill:(CAShapeLayer *)fill;
@end

@interface ESP_View : UIView

@property (nonatomic, strong) MenuView *menuView;

- (instancetype)initWithFrame:(CGRect)frame;
- (void)update_data;
@end
