// panel.mm — меню сервиса, переписано с нуля под синтетические HID-тачи.
//
// Почему не gesture recognizers: синтетические тачи HUD-процесса приходят
// пачками свежих UITouch, из-за чего UIPanGestureRecognizer показывает
// мусорный translation (телепорты) и конфликтует с контролами.
// Здесь вся обработка — в touchesBegan/Moved/Ended самой панели:
//  - панель получает все тачи по себе (hitTest всегда возвращает self
//    внутри своих границ, все сабвьюхи non-interactive);
//  - зоны контролов считаются из фактических координат тача;
//  - драг панели — только за шапку (или за свёрнутую пилюлю);
//  - слайдеры — значение из проекции точки тача в оконных координатах
//    на ось трека (работает при любом повороте иерархии).

#import "panel.h"
#import "stream.h"
#import "../sources/ServiceHelper.h"
#include "obfusheader.h"

static const CGFloat kMVScale     = 0.9;
static const CGFloat kMVPanelW    = 400.0;
static const CGFloat kMVPanelH    = 400.0;
static const CGFloat kMVSidebarW  = 118.0;
static const CGFloat kMVHeaderH   = 44.0;
static const CGFloat kMVRowH      = 38.0;
static const CGFloat kMVSliderRowH = 34.0;
static const CGFloat kMVRowGap    = 6.0;
static const CGFloat kMVCollapsedW = 92.0;

static inline CGFloat MV(CGFloat value) { return value * kMVScale; }

static UIColor *MVAccent(void)
{
    return [UIColor colorWithRed:0.40 green:0.48 blue:0.98 alpha:1.0];
}

static UIColor *MVPanelBackground(void)
{
    return [UIColor colorWithWhite:0.075 alpha:0.96];
}

static void MVApplyVisualDefaults(void)
{
    svc_box_outline   = false;
    svc_box_fill      = false;
    svc_box_corner    = false;
    svc_box_style     = 0;
    svc_box_3d        = false;
    svc_box_3d_corner = false;
    svc_line_enabled  = false;
    svc_line_outline  = false;
    svc_snapline      = false;
    svc_skeleton_enabled     = false;
    svc_weapon_enabled       = false;
    svc_weapon_icon_enabled  = false;
    svc_name_outline         = false;
    svc_health_bar_outline   = false;
    svc_invisible  = false;
    svc_addscore   = false;
    svc_inf_ammo   = false;
    svc_no_spread  = false;
    svc_air_jump   = false;
    svc_fast_knife = false;
    svc_bunny_hop  = false;
    svc_wallshot   = false;
    svc_fire_rate  = false;
    svc_rcs_enabled       = false;
    viewmodel_enabled     = false;
    svc_team_check        = true;
    svc_circle_enabled      = false;
    svc_circle_size         = 12.0f;
    svc_circle_brightness   = 1.0f;
    svc_circle_transparency = 0.15f;
    svc_hide_button         = false;
}

#pragma mark - Toggle row (только отрисовка, без жестов)

@interface SvcToggleRow : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIView *trackView;
@property (nonatomic, strong) UIView *knobView;
@property (nonatomic, assign) BOOL on;
- (instancetype)initWithTitle:(NSString *)title on:(BOOL)on;
@end

@implementation SvcToggleRow

- (instancetype)initWithTitle:(NSString *)title on:(BOOL)on
{
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    _on = on;

    self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.055];
    self.layer.cornerRadius = MV(10.0);
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.06].CGColor;
    self.userInteractionEnabled = NO;

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
    _titleLabel.font = [UIFont systemFontOfSize:MV(15.0) weight:UIFontWeightMedium];
    [self addSubview:_titleLabel];

    _trackView = [[UIView alloc] init];
    _trackView.layer.cornerRadius = MV(10.0);
    [self addSubview:_trackView];

    _knobView = [[UIView alloc] init];
    _knobView.backgroundColor = [UIColor whiteColor];
    _knobView.layer.cornerRadius = MV(8.0);
    _knobView.layer.shadowColor = [UIColor blackColor].CGColor;
    _knobView.layer.shadowOpacity = 0.22f;
    _knobView.layer.shadowRadius = MV(2.0);
    _knobView.layer.shadowOffset = CGSizeMake(0, MV(1.0));
    [_trackView addSubview:_knobView];
    return self;
}

- (void)layoutSubviews
{
    [super layoutSubviews];
    CGFloat trackW = MV(38.0);
    CGFloat trackH = MV(20.0);
    CGFloat knobSize = MV(16.0);
    CGFloat pad = (trackH - knobSize) / 2.0;

    self.titleLabel.frame = CGRectMake(MV(14.0), 0, self.bounds.size.width - trackW - MV(36.0), self.bounds.size.height);
    self.trackView.frame = CGRectMake(self.bounds.size.width - trackW - MV(14.0), (self.bounds.size.height - trackH) / 2.0, trackW, trackH);
    self.trackView.backgroundColor = self.on ? MVAccent() : [UIColor colorWithWhite:1.0 alpha:0.16];
    CGFloat knobX = self.on ? (trackW - knobSize - pad) : pad;
    self.knobView.frame = CGRectMake(knobX, pad, knobSize, knobSize);
}

@end

#pragma mark - Slider row (только отрисовка, без жестов)

@interface SvcSliderRow : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) UIView *trackView;
@property (nonatomic, strong) UIView *fillView;
@property (nonatomic, strong) UIView *knobView;
@property (nonatomic, assign) float minValue;
@property (nonatomic, assign) float maxValue;
@property (nonatomic, assign) float value;
- (instancetype)initWithTitle:(NSString *)title minValue:(float)minValue maxValue:(float)maxValue value:(float)value format:(NSString *)format;
- (void)refreshIndicators;
@end

@implementation SvcSliderRow
{
    NSString *_format;
}

- (instancetype)initWithTitle:(NSString *)title minValue:(float)minValue maxValue:(float)maxValue value:(float)value format:(NSString *)format
{
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    _format = [format copy];
    _minValue = minValue;
    _maxValue = maxValue;
    _value = value;

    self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.055];
    self.layer.cornerRadius = MV(10.0);
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.06].CGColor;
    self.userInteractionEnabled = NO;

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
    _titleLabel.font = [UIFont systemFontOfSize:MV(15.0) weight:UIFontWeightMedium];
    [self addSubview:_titleLabel];

    _valueLabel = [[UILabel alloc] init];
    _valueLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.75];
    _valueLabel.font = [UIFont systemFontOfSize:MV(13.0) weight:UIFontWeightSemibold];
    _valueLabel.textAlignment = NSTextAlignmentRight;
    [self addSubview:_valueLabel];

    _trackView = [[UIView alloc] init];
    _trackView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.16];
    _trackView.layer.cornerRadius = MV(3.0);
    [self addSubview:_trackView];

    _fillView = [[UIView alloc] init];
    _fillView.backgroundColor = MVAccent();
    _fillView.layer.cornerRadius = MV(3.0);
    [_trackView addSubview:_fillView];

    _knobView = [[UIView alloc] init];
    _knobView.backgroundColor = [UIColor whiteColor];
    _knobView.layer.cornerRadius = MV(8.0);
    _knobView.layer.shadowColor = [UIColor blackColor].CGColor;
    _knobView.layer.shadowOpacity = 0.22f;
    _knobView.layer.shadowRadius = MV(2.0);
    _knobView.layer.shadowOffset = CGSizeMake(0, MV(1.0));
    [self addSubview:_knobView];
    return self;
}

- (void)layoutSubviews
{
    [super layoutSubviews];
    CGFloat valueW = MV(46.0);
    self.titleLabel.frame = CGRectMake(MV(14.0), 0, MV(118.0), self.bounds.size.height);
    self.valueLabel.frame = CGRectMake(self.bounds.size.width - valueW - MV(12.0), 0, valueW, self.bounds.size.height);
    CGFloat trackH = MV(6.0);
    self.trackView.frame = CGRectMake(MV(138.0), (self.bounds.size.height - trackH) / 2.0,
                                      self.bounds.size.width - MV(138.0) - valueW - MV(18.0), trackH);
    [self refreshIndicators];
}

- (void)refreshIndicators
{
    float range = self.maxValue - self.minValue;
    float ratio = range > 0 ? (self.value - self.minValue) / range : 0;
    ratio = MIN(MAX(ratio, 0), 1);
    CGFloat trackW = self.trackView.bounds.size.width;
    CGFloat knobSize = MV(16.0);
    CGFloat knobX = ratio * MAX(trackW - knobSize, 0);
    self.fillView.frame = CGRectMake(0, 0, knobX + knobSize / 2.0, self.trackView.bounds.size.height);
    self.knobView.frame = CGRectMake(self.trackView.frame.origin.x + knobX,
                                     (self.bounds.size.height - knobSize) / 2.0, knobSize, knobSize);
    self.valueLabel.text = [NSString stringWithFormat:_format, self.value];
}

@end

#pragma mark - Tab button (только отрисовка, тапы обрабатывает панель)

@interface SvcTabButton : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, assign) BOOL active;
- (instancetype)initWithTitle:(NSString *)title;
- (void)setActive:(BOOL)active;
@end

@implementation SvcTabButton

- (instancetype)initWithTitle:(NSString *)title
{
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    self.layer.cornerRadius = MV(9.0);
    self.userInteractionEnabled = NO;

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.font = [UIFont systemFontOfSize:MV(14.0) weight:UIFontWeightSemibold];
    [self addSubview:_titleLabel];
    [self setActive:NO];
    return self;
}

- (void)layoutSubviews
{
    [super layoutSubviews];
    self.titleLabel.frame = CGRectInset(self.bounds, MV(12.0), 0);
}

- (void)setActive:(BOOL)active
{
    _active = active;
    self.backgroundColor = active ? [MVAccent() colorWithAlphaComponent:0.20] : [UIColor clearColor];
    self.titleLabel.textColor = active ? MVAccent() : [UIColor colorWithWhite:1.0 alpha:0.58];
}

@end

#pragma mark - Panel

// Индексы строк Visual: 0 Box, 1 HP, 2 Name, 3 Circle, 4 Size, 5 Brightness, 6 Transparency.
// Settings: 0 Hide Button (тогл), кнопка Unload отдельно.
enum {
    kSvcHitNone = -1,
    kSvcHitHeader = 0,
    kSvcHitBrand,
    kSvcHitChevron,
    kSvcHitTab0,
    kSvcHitTab1,
    kSvcHitToggleBase = 10,   // + индекс строки (0..3 visual, 7 = hide)
    kSvcHitSliderBase = 20,   // + индекс слайдера (0..2)
    kSvcHitUnload = 30,
    kSvcHitCollapsed = 40,
};

@interface StreamPanelView () <UIGestureRecognizerDelegate>
@end

@implementation StreamPanelView
{
    UIView *_sidebar;
    UIView *_content;
    UIView *_header;
    UILabel *_headerTitle;
    UILabel *_chevron;
    UILabel *_brand;
    UILabel *_pillLabel;
    UIView *_visualPage;
    UIView *_settingsPage;
    NSArray<SvcTabButton *> *_tabs;
    SvcToggleRow *_toggles[4];
    SvcSliderRow *_sliders[3];
    UIView *_unloadButton;
    UILabel *_unloadLabel;
    SvcToggleRow *_hideRow;
    NSInteger _tabIndex;
    BOOL _collapsed;

    // Тач-состояние (ручная обработка, без жест-рекогнайзеров)
    int _downHit;
    int _activeSlider;
    CGPoint _downPoint;
    CGPoint _downWindowPoint;
    CGPoint _dragStartTouch;
    CGPoint _dragStartCenter;
    BOOL _draggingPanel;
}

- (instancetype)initWithFrame:(CGRect)frame
{
    CGRect initial = CGRectMake(frame.origin.x, frame.origin.y, MV(kMVPanelW), MV(kMVPanelH));
    self = [super initWithFrame:initial];
    if (!self) return nil;

    MVApplyVisualDefaults();

    self.backgroundColor = MVPanelBackground();
    self.layer.cornerRadius = MV(16.0);
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
    self.clipsToBounds = YES;
    self.userInteractionEnabled = YES;
    _downHit = kSvcHitNone;
    _activeSlider = -1;

    _sidebar = [[UIView alloc] init];
    _sidebar.backgroundColor = [UIColor colorWithWhite:0.105 alpha:1.0];
    [self addSubview:_sidebar];

    _brand = [[UILabel alloc] init];
    _brand.text = @(OBF("Menu"));
    _brand.textColor = [UIColor colorWithWhite:1.0 alpha:0.94];
    _brand.font = [UIFont systemFontOfSize:MV(17.0) weight:UIFontWeightBold];
    [_sidebar addSubview:_brand];

    SvcTabButton *visualTab = [[SvcTabButton alloc] initWithTitle:@(OBF("Visuals"))];
    SvcTabButton *settingsTab = [[SvcTabButton alloc] initWithTitle:@(OBF("Settings"))];
    _tabs = @[visualTab, settingsTab];
    [_sidebar addSubview:visualTab];
    [_sidebar addSubview:settingsTab];

    _content = [[UIView alloc] init];
    _content.backgroundColor = [UIColor clearColor];
    [self addSubview:_content];

    _header = [[UIView alloc] init];
    _header.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.04];
    [_content addSubview:_header];

    _headerTitle = [[UILabel alloc] init];
    _headerTitle.textColor = [UIColor colorWithWhite:1.0 alpha:0.94];
    _headerTitle.font = [UIFont systemFontOfSize:MV(17.0) weight:UIFontWeightBold];
    [_header addSubview:_headerTitle];

    _chevron = [[UILabel alloc] init];
    _chevron.text = @"–";
    _chevron.textAlignment = NSTextAlignmentCenter;
    _chevron.textColor = [UIColor colorWithWhite:1.0 alpha:0.55];
    _chevron.font = [UIFont systemFontOfSize:MV(19.0) weight:UIFontWeightSemibold];
    [_header addSubview:_chevron];

    _pillLabel = [[UILabel alloc] init];
    _pillLabel.text = @(OBF("Menu"));
    _pillLabel.textAlignment = NSTextAlignmentCenter;
    _pillLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.94];
    _pillLabel.font = [UIFont systemFontOfSize:MV(15.0) weight:UIFontWeightBold];
    [self addSubview:_pillLabel];

    _visualPage = [[UIView alloc] init];
    _visualPage.backgroundColor = [UIColor clearColor];
    [_content addSubview:_visualPage];

    _settingsPage = [[UIView alloc] init];
    _settingsPage.backgroundColor = [UIColor clearColor];
    _settingsPage.hidden = YES;
    [_content addSubview:_settingsPage];

    _toggles[0] = [[SvcToggleRow alloc] initWithTitle:@(OBF("Box")) on:svc_box_enabled];
    _toggles[1] = [[SvcToggleRow alloc] initWithTitle:@(OBF("HP")) on:(svc_health_enabled || svc_health_bar_enabled)];
    _toggles[2] = [[SvcToggleRow alloc] initWithTitle:@(OBF("Name")) on:svc_name_enabled];
    _toggles[3] = [[SvcToggleRow alloc] initWithTitle:@(OBF("Handcam")) on:svc_circle_enabled];
    for (int i = 0; i < 4; i++) {
        _toggles[i].userInteractionEnabled = NO;
        [_visualPage addSubview:_toggles[i]];
    }

    _sliders[0] = [[SvcSliderRow alloc] initWithTitle:@(OBF("Size")) minValue:4.0f maxValue:60.0f value:svc_circle_size format:@"%.0f"];
    _sliders[1] = [[SvcSliderRow alloc] initWithTitle:@(OBF("Brightness")) minValue:0.1f maxValue:1.0f value:svc_circle_brightness format:@"%.2f"];
    _sliders[2] = [[SvcSliderRow alloc] initWithTitle:@(OBF("Transparency")) minValue:0.0f maxValue:1.0f value:svc_circle_transparency format:@"%.2f"];
    for (int i = 0; i < 3; i++) {
        _sliders[i].userInteractionEnabled = NO;
        [_visualPage addSubview:_sliders[i]];
    }

    _hideRow = [[SvcToggleRow alloc] initWithTitle:@(OBF("Hide Button")) on:svc_hide_button];
    _hideRow.userInteractionEnabled = NO;
    [_settingsPage addSubview:_hideRow];

    _unloadButton = [[UIView alloc] init];
    _unloadButton.backgroundColor = [UIColor colorWithRed:0.85 green:0.25 blue:0.25 alpha:0.12];
    _unloadButton.layer.cornerRadius = MV(10.0);
    _unloadButton.layer.borderWidth = 1.0;
    _unloadButton.layer.borderColor = [UIColor colorWithRed:0.85 green:0.25 blue:0.25 alpha:0.35].CGColor;
    [_settingsPage addSubview:_unloadButton];

    _unloadLabel = [[UILabel alloc] init];
    _unloadLabel.text = @(OBF("Unload"));
    _unloadLabel.textColor = [UIColor colorWithRed:0.95 green:0.35 blue:0.35 alpha:1.0];
    _unloadLabel.font = [UIFont systemFontOfSize:MV(15.0) weight:UIFontWeightSemibold];
    _unloadLabel.textAlignment = NSTextAlignmentCenter;
    [_unloadButton addSubview:_unloadLabel];

    [self selectTab:0];
    return self;
}

- (void)layoutSubviews
{
    [super layoutSubviews];

    CGFloat panelW = MV(kMVPanelW);
    CGFloat sidebarW = MV(kMVSidebarW);
    CGFloat headerH = MV(kMVHeaderH);

    if (_collapsed) {
        _sidebar.hidden = YES;
        _content.frame = self.bounds;
        _header.frame = CGRectMake(0, 0, self.bounds.size.width, headerH);
        _visualPage.hidden = YES;
        _settingsPage.hidden = YES;
        _pillLabel.hidden = NO;
        _pillLabel.frame = self.bounds;
    } else {
        _sidebar.hidden = NO;
        _pillLabel.hidden = YES;
        _visualPage.hidden = (_tabIndex != 0);
        _settingsPage.hidden = (_tabIndex != 1);
        _sidebar.frame = CGRectMake(0, 0, sidebarW, self.bounds.size.height);
        _brand.frame = CGRectMake(MV(16.0), MV(13.0), MV(74.0), MV(24.0));
        for (NSUInteger i = 0; i < _tabs.count; i++) {
            _tabs[i].frame = [self tabRectForIndex:(int)i];
        }

        _content.frame = CGRectMake(sidebarW + 1.0, 0, panelW - sidebarW - 1.0, self.bounds.size.height);
        _header.frame = CGRectMake(0, 0, _content.bounds.size.width, headerH);
        _visualPage.frame = CGRectMake(0, headerH, _content.bounds.size.width, _content.bounds.size.height - headerH);
        _settingsPage.frame = _visualPage.frame;

        CGFloat rowX = MV(16.0);
        CGFloat rowW = _visualPage.bounds.size.width - MV(32.0);
        CGFloat y = MV(10.0);
        for (int i = 0; i < 4; i++) {
            _toggles[i].frame = CGRectMake(rowX, y, rowW, MV(kMVRowH));
            y += MV(kMVRowH + kMVRowGap);
        }
        for (int i = 0; i < 3; i++) {
            _sliders[i].frame = CGRectMake(rowX, y, rowW, MV(kMVSliderRowH));
            y += MV(kMVSliderRowH + kMVRowGap);
        }

        _hideRow.frame = CGRectMake(rowX, MV(10.0), rowW, MV(kMVRowH));
        _unloadButton.frame = CGRectMake(rowX, MV(10.0) + MV(kMVRowH + kMVRowGap), rowW, MV(42.0));
        _unloadLabel.frame = _unloadButton.bounds;
    }

    // Hide Button действует только в свёрнутом виде: пилюля полностью
    // прозрачна (фон, обводка, текст), но тапабельна — панель остаётся
    // hit-testable, прозрачны только её слои и лейблы.
    BOOL hiddenCollapsed = svc_hide_button && _collapsed;
    self.backgroundColor = hiddenCollapsed ? [UIColor clearColor] : MVPanelBackground();
    self.layer.borderWidth = hiddenCollapsed ? 0.0 : 1.0;
    self.layer.borderColor = hiddenCollapsed ? [UIColor clearColor].CGColor : [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
    _header.backgroundColor = hiddenCollapsed ? [UIColor clearColor] : [UIColor colorWithWhite:1.0 alpha:0.04];
    _pillLabel.alpha = hiddenCollapsed ? 0.0 : 1.0;
    _headerTitle.alpha = hiddenCollapsed ? 0.0 : 1.0;
    _chevron.alpha = hiddenCollapsed ? 0.0 : 1.0;

    _headerTitle.frame = CGRectMake(MV(16.0), 0, _header.bounds.size.width - MV(64.0), headerH);
    _chevron.frame = CGRectMake(_header.bounds.size.width - MV(40.0), 0, MV(32.0), headerH);
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event
{
    // Свёрнутая пилюля (в т.ч. невидимая при Hide) ловит тапы с запасом:
    // точное попадание в невидимую кнопку пальцем не требуется.
    if (_collapsed) {
        return CGRectContainsPoint(CGRectInset(self.bounds, -MV(24.0), -MV(14.0)), point);
    }
    return [super pointInside:point withEvent:event];
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event
{
    // Все сабвьюхи non-interactive: тачи всегда принимает сама панель.
    return [self pointInside:point withEvent:event] ? self : nil;
}

- (void)selectTab:(NSInteger)index
{
    _tabIndex = index;
    _visualPage.hidden = (index != 0);
    _settingsPage.hidden = (index != 1);
    _headerTitle.text = (index == 0) ? @(OBF("Visuals")) : @(OBF("Settings"));
    [self setNeedsLayout];
}

- (void)setCollapsed:(BOOL)collapsed
{
    if (_collapsed == collapsed) return;
    _collapsed = collapsed;

    CGRect oldFrame = self.frame;
    CGFloat newW = collapsed ? MV(kMVCollapsedW) : MV(kMVPanelW);
    CGFloat newH = collapsed ? MV(kMVHeaderH) : MV(kMVPanelH);
    self.bounds = CGRectMake(0, 0, newW, newH);
    // левый верхний угол не прыгает при сворачивании/разворачивании
    [self setCenterClamped:CGPointMake(oldFrame.origin.x + newW / 2.0, oldFrame.origin.y + newH / 2.0)];
    [self setNeedsLayout];
}

- (void)setCenterClamped:(CGPoint)center
{
    UIView *parent = self.superview;
    if (!parent) {
        self.center = center;
        return;
    }

    CGFloat halfW = self.bounds.size.width / 2.0;
    CGFloat halfH = self.bounds.size.height / 2.0;
    CGFloat parentW = parent.bounds.size.width;
    CGFloat parentH = parent.bounds.size.height;

    CGFloat x = center.x;
    CGFloat y = center.y;
    x = parentW >= self.bounds.size.width ? MIN(MAX(x, halfW), parentW - halfW) : parentW / 2.0;
    y = parentH >= self.bounds.size.height ? MIN(MAX(y, halfH), parentH - halfH) : parentH / 2.0;
    self.center = CGPointMake(x, y);
}

- (void)centerPanel
{
    UIView *parent = self.superview;
    if (!parent) return;
    [self setCenterClamped:CGPointMake(CGRectGetMidX(parent.bounds), CGRectGetMidY(parent.bounds))];
}

// Прямоугольники контролов в координатах панели (совпадают с layoutSubviews).
- (CGRect)brandRect
{
    return CGRectMake(MV(16.0), MV(13.0), MV(74.0), MV(24.0));
}

- (CGRect)tabRectForIndex:(int)index
{
    return CGRectMake(MV(10.0), MV(64.0) + index * MV(44.0), MV(kMVSidebarW) - MV(20.0), MV(36.0));
}

- (CGRect)visualRowRectForIndex:(int)index
{
    CGFloat sidebarW = MV(kMVSidebarW);
    CGFloat rowW = MV(kMVPanelW) - sidebarW - 1.0 - MV(32.0);
    CGFloat rowX = sidebarW + 1.0 + MV(16.0);
    CGFloat y = MV(kMVHeaderH) + MV(10.0);
    if (index < 4) {
        return CGRectMake(rowX, y + index * MV(kMVRowH + kMVRowGap), rowW, MV(kMVRowH));
    }
    CGFloat sliderBase = y + 4.0 * MV(kMVRowH + kMVRowGap);
    return CGRectMake(rowX, sliderBase + (index - 4) * MV(kMVSliderRowH + kMVRowGap), rowW, MV(kMVSliderRowH));
}

- (CGRect)settingsRowRect
{
    CGFloat sidebarW = MV(kMVSidebarW);
    CGFloat rowW = MV(kMVPanelW) - sidebarW - 1.0 - MV(32.0);
    return CGRectMake(sidebarW + 1.0 + MV(16.0), MV(kMVHeaderH) + MV(10.0), rowW, MV(kMVRowH));
}

- (CGRect)unloadRect
{
    CGRect r = [self settingsRowRect];
    return CGRectMake(r.origin.x, r.origin.y + MV(kMVRowH + kMVRowGap), r.size.width, MV(42.0));
}

- (CGRect)chevronRect
{
    CGFloat contentW = MV(kMVPanelW) - MV(kMVSidebarW) - 1.0;
    return CGRectMake(MV(kMVSidebarW) + 1.0 + contentW - MV(40.0), 0, MV(32.0), MV(kMVHeaderH));
}

- (void)refreshToggleRow:(int)index
{
    if (index < 4) {
        _toggles[index].on = index == 0 ? svc_box_enabled : index == 1 ? (svc_health_enabled || svc_health_bar_enabled) : index == 2 ? svc_name_enabled : svc_circle_enabled;
        [_toggles[index] setNeedsLayout];
    } else if (index == 7) {
        _hideRow.on = svc_hide_button;
        [_hideRow setNeedsLayout];
    }
}

- (void)applyToggleIndex:(int)index
{
    switch (index) {
        case 0:
            svc_box_enabled = !svc_box_enabled;
            if (svc_box_enabled) {
                svc_box_outline = false;
                svc_box_fill = false;
                svc_box_corner = false;
                svc_box_style = 0;
                svc_box_3d = false;
            }
            break;
        case 1:
            svc_health_enabled = !svc_health_enabled;
            svc_health_bar_enabled = svc_health_enabled;
            svc_health_bar_outline = false;
            break;
        case 2:
            svc_name_enabled = !svc_name_enabled;
            break;
        case 3:
            svc_circle_enabled = !svc_circle_enabled;
            break;
        case 7:
            svc_hide_button = !svc_hide_button;
            break;
        default:
            break;
    }
    [self refreshToggleRow:index];
    [self setNeedsLayout];
}

- (void)applySlider:(int)index windowPoint:(CGPoint)windowPoint
{
    if (index < 0 || index > 2) return;
    SvcSliderRow *row = _sliders[index];
    UIView *track = row.trackView;
    CGPoint a = [track convertPoint:CGPointZero toView:nil];
    CGPoint b = [track convertPoint:CGPointMake(track.bounds.size.width, 0) toView:nil];
    double abx = b.x - a.x;
    double aby = b.y - a.y;
    double len2 = abx * abx + aby * aby;
    if (len2 <= 0) return;
    double ratio = ((windowPoint.x - a.x) * abx + (windowPoint.y - a.y) * aby) / len2;
    ratio = MIN(MAX(ratio, 0), 1);
    float value = row.minValue + (float)ratio * (row.maxValue - row.minValue);
    row.value = value;
    [row refreshIndicators];
    if (index == 0) svc_circle_size = value;
    else if (index == 1) svc_circle_brightness = value;
    else svc_circle_transparency = value;
}

#pragma mark - Touches (ручная обработка синтетических HID-тачей)

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    UITouch *touch = touches.anyObject;
    if (!touch) return;
    _downPoint = [touch locationInView:self];
    _downWindowPoint = [touch locationInView:nil];
    _dragStartCenter = self.center;
    _draggingPanel = NO;
    _activeSlider = -1;
    _downHit = kSvcHitNone;

    if (_collapsed) {
        _downHit = kSvcHitCollapsed;
        _draggingPanel = YES;
        return;
    }

    if (CGRectContainsPoint([self brandRect], _downPoint)) {
        _downHit = kSvcHitBrand;
        return;
    }
    for (int i = 0; i < 2; i++) {
        if (CGRectContainsPoint([self tabRectForIndex:i], _downPoint)) {
            _downHit = (i == 0 ? kSvcHitTab0 : kSvcHitTab1);
            return;
        }
    }
    if (CGRectContainsPoint([self chevronRect], _downPoint)) {
        _downHit = kSvcHitChevron;
        _draggingPanel = YES;
        return;
    }
    if (_downPoint.y < MV(kMVHeaderH)) {
        _downHit = kSvcHitHeader;
        _draggingPanel = YES;
        return;
    }

    if (_tabIndex == 0) {
        for (int i = 0; i < 4; i++) {
            if (CGRectContainsPoint([self visualRowRectForIndex:i], _downPoint)) {
                _downHit = kSvcHitToggleBase + i;
                return;
            }
        }
        for (int i = 0; i < 3; i++) {
            if (CGRectContainsPoint([self visualRowRectForIndex:4 + i], _downPoint)) {
                _downHit = kSvcHitSliderBase + i;
                _activeSlider = i;
                [self applySlider:i windowPoint:_downWindowPoint];
                return;
            }
        }
    } else {
        if (CGRectContainsPoint([self settingsRowRect], _downPoint)) {
            _downHit = kSvcHitToggleBase + 7;
            return;
        }
        if (CGRectContainsPoint([self unloadRect], _downPoint)) {
            _downHit = kSvcHitUnload;
            return;
        }
    }
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    UITouch *touch = touches.anyObject;
    if (!touch) return;

    if (_activeSlider >= 0) {
        [self applySlider:_activeSlider windowPoint:[touch locationInView:nil]];
        return;
    }

    if (_draggingPanel && self.superview) {
        CGPoint current = [touch locationInView:nil];
        CGPoint startLocal = [self.superview convertPoint:_downWindowPoint fromView:nil];
        CGPoint currentLocal = [self.superview convertPoint:current fromView:nil];
        [self setCenterClamped:CGPointMake(_dragStartCenter.x + (currentLocal.x - startLocal.x),
                                           _dragStartCenter.y + (currentLocal.y - startLocal.y))];
    }
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    UITouch *touch = touches.anyObject;
    int hit = _downHit;
    BOOL wasDraggingPanel = _draggingPanel;
    _draggingPanel = NO;
    _activeSlider = -1;
    _downHit = kSvcHitNone;
    if (!touch) return;

    CGPoint endPoint = [touch locationInView:self];
    // Дистанция тапа — в оконных координатах: панельные при драге едут
    // вместе с пальцем и занижают перемещение.
    CGPoint endWindowPoint = [touch locationInView:nil];
    CGFloat moveDist = hypot(endWindowPoint.x - _downWindowPoint.x, endWindowPoint.y - _downWindowPoint.y);
    BOOL isTap = moveDist < MV(10.0);
    if (!isTap && hit != kSvcHitCollapsed) return;
    if (hit == kSvcHitCollapsed && moveDist >= MV(16.0)) return;

    switch (hit) {
        case kSvcHitCollapsed:
            [self setCollapsed:NO];
            break;
        case kSvcHitBrand:
        case kSvcHitChevron:
            if (CGRectContainsPoint(hit == kSvcHitBrand ? [self brandRect] : [self chevronRect], endPoint)) {
                [self setCollapsed:!_collapsed];
            }
            break;
        case kSvcHitTab0:
            if (CGRectContainsPoint([self tabRectForIndex:0], endPoint)) [self selectTab:0];
            break;
        case kSvcHitTab1:
            if (CGRectContainsPoint([self tabRectForIndex:1], endPoint)) [self selectTab:1];
            break;
        case kSvcHitUnload:
            if (CGRectContainsPoint([self unloadRect], endPoint)) ServiceSetRunning(NO);
            break;
        default:
            if (hit >= kSvcHitToggleBase && hit < kSvcHitToggleBase + 10) {
                int idx = hit - kSvcHitToggleBase;
                CGRect rect = (idx == 7) ? [self settingsRowRect] : [self visualRowRectForIndex:idx];
                if (CGRectContainsPoint(rect, endPoint)) {
                    [self applyToggleIndex:idx];
                }
            }
            break;
    }
    (void)wasDraggingPanel;
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    _downHit = kSvcHitNone;
    _activeSlider = -1;
    _draggingPanel = NO;
}

// Совместимость с интерфейсом stream.h: прямой вызов от жест-рекогнайзера
// больше не используется, но метод оставлен для внешнего интерфейса.
- (void)handlePan:(UIPanGestureRecognizer *)gesture
{
    if (!self.superview) return;
    if (gesture.state == UIGestureRecognizerStateBegan) {
        _dragStartCenter = self.center;
        _dragStartTouch = [gesture locationInView:nil];
    } else if (gesture.state == UIGestureRecognizerStateChanged) {
        CGPoint current = [gesture locationInView:nil];
        CGPoint startLocal = [self.superview convertPoint:_dragStartTouch fromView:nil];
        CGPoint currentLocal = [self.superview convertPoint:current fromView:nil];
        [self setCenterClamped:CGPointMake(_dragStartCenter.x + (currentLocal.x - startLocal.x),
                                           _dragStartCenter.y + (currentLocal.y - startLocal.y))];
    }
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch
{
    return NO;
}

@end
