// panel.mm — компактное UIKit-меню сервиса (переписано с нуля).
//
// Устройство ввода в HUD-процессе — синтетические HID-тачи, поэтому:
//  - панель двигается только за шапку (UIPanGestureRecognizer на header);
//    тачи по контролам панельный драг не перехватывает;
//  - тоглы/кнопки/табы — UITapGestureRecognizer на самих контролах;
//  - слайдеры — UIPanGestureRecognizer на строке слайдера, значение
//    считается из фактической координаты тача (locationInView:),
//    translationInView: на синтетических тачах врёт (телепорты меню).
// Лейаут — весь в layoutSubviews из порядка контролов страниц.

#import "panel.h"
#import "stream.h"
#import "../sources/ServiceHelper.h"
#include "obfusheader.h"

static const CGFloat kMVScale   = 0.9;
static const CGFloat kMVPanelW  = 400.0;
static const CGFloat kMVPanelH  = 400.0;
static const CGFloat kMVSidebarW = 118.0;
static const CGFloat kMVHeaderH = 44.0;
static const CGFloat kMVRowH    = 38.0;
static const CGFloat kMVRowGap  = 6.0;
static const CGFloat kMVSliderRowH = 34.0;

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

#pragma mark - Toggle row

@interface SvcToggleRow : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIView *trackView;
@property (nonatomic, strong) UIView *knobView;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, copy) void (^onChange)(BOOL on);
- (instancetype)initWithTitle:(NSString *)title on:(BOOL)on;
@end

@implementation SvcToggleRow

- (instancetype)initWithTitle:(NSString *)title on:(BOOL)on
{
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.055];
    self.layer.cornerRadius = MV(10.0);
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.06].CGColor;
    self.userInteractionEnabled = YES;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _on = on;

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
    _titleLabel.font = [UIFont systemFontOfSize:MV(15.0) weight:UIFontWeightMedium];
    _titleLabel.userInteractionEnabled = NO;
    [self addSubview:_titleLabel];

    _trackView = [[UIView alloc] init];
    _trackView.layer.cornerRadius = MV(10.0);
    _trackView.userInteractionEnabled = NO;
    [self addSubview:_trackView];

    _knobView = [[UIView alloc] init];
    _knobView.backgroundColor = [UIColor whiteColor];
    _knobView.layer.cornerRadius = MV(8.0);
    _knobView.layer.shadowColor = [UIColor blackColor].CGColor;
    _knobView.layer.shadowOpacity = 0.22f;
    _knobView.layer.shadowRadius = MV(2.0);
    _knobView.layer.shadowOffset = CGSizeMake(0, MV(1.0));
    _knobView.userInteractionEnabled = NO;
    [_trackView addSubview:_knobView];

    [_trackView addSubview:_knobView];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap)];
    [self addGestureRecognizer:tap];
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

- (void)handleTap
{
    self.on = !self.on;
    [UIView animateWithDuration:0.16 animations:^{
        [self layoutSubviews];
    }];
    if (self.onChange) self.onChange(self.on);
}

@end

#pragma mark - Slider row

@interface SvcSliderRow : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *valueLabel;
@property (nonatomic, strong) UIView *trackView;
@property (nonatomic, strong) UIView *fillView;
@property (nonatomic, strong) UIView *knobView;
@property (nonatomic, assign) float minValue;
@property (nonatomic, assign) float maxValue;
@property (nonatomic, assign) float value;
@property (nonatomic, copy) void (^onChange)(float value);
- (instancetype)initWithTitle:(NSString *)title minValue:(float)minValue maxValue:(float)maxValue value:(float)value format:(NSString *)format;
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
    self.userInteractionEnabled = YES;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth;

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
    _titleLabel.font = [UIFont systemFontOfSize:MV(15.0) weight:UIFontWeightMedium];
    _titleLabel.userInteractionEnabled = NO;
    [self addSubview:_titleLabel];

    _valueLabel = [[UILabel alloc] init];
    _valueLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.75];
    _valueLabel.font = [UIFont systemFontOfSize:MV(13.0) weight:UIFontWeightSemibold];
    _valueLabel.textAlignment = NSTextAlignmentRight;
    _valueLabel.userInteractionEnabled = NO;
    [self addSubview:_valueLabel];

    _trackView = [[UIView alloc] init];
    _trackView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.16];
    _trackView.layer.cornerRadius = MV(3.0);
    _trackView.userInteractionEnabled = NO;
    [self addSubview:_trackView];

    _fillView = [[UIView alloc] init];
    _fillView.backgroundColor = MVAccent();
    _fillView.layer.cornerRadius = MV(3.0);
    _fillView.userInteractionEnabled = NO;
    [_trackView addSubview:_fillView];

    _knobView = [[UIView alloc] init];
    _knobView.backgroundColor = [UIColor whiteColor];
    _knobView.layer.cornerRadius = MV(8.0);
    _knobView.layer.shadowColor = [UIColor blackColor].CGColor;
    _knobView.layer.shadowOpacity = 0.22f;
    _knobView.layer.shadowRadius = MV(2.0);
    _knobView.layer.shadowOffset = CGSizeMake(0, MV(1.0));
    _knobView.userInteractionEnabled = NO;
    [self addSubview:_knobView];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    pan.cancelsTouchesInView = NO;
    [self addGestureRecognizer:pan];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
    [self addGestureRecognizer:tap];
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

- (void)applyWindowPoint:(CGPoint)windowPoint
{
    // Значение — проекция фактической точки тача (оконные координаты) на ось
    // трека в тех же координатах. Работает при любом повороте иерархии:
    // тянем к визуальному правому концу трека — значение растёт.
    CGPoint a = [self.trackView convertPoint:CGPointZero toView:nil];
    CGPoint b = [self.trackView convertPoint:CGPointMake(self.trackView.bounds.size.width, 0) toView:nil];
    double abx = b.x - a.x;
    double aby = b.y - a.y;
    double len2 = abx * abx + aby * aby;
    if (len2 <= 0) return;
    double ratio = ((windowPoint.x - a.x) * abx + (windowPoint.y - a.y) * aby) / len2;
    ratio = MIN(MAX(ratio, 0), 1);
    self.value = self.minValue + (float)ratio * (self.maxValue - self.minValue);
    [self refreshIndicators];
    if (self.onChange) self.onChange(self.value);
}

- (void)handlePan:(UIPanGestureRecognizer *)gesture
{
    if (gesture.state == UIGestureRecognizerStateBegan || gesture.state == UIGestureRecognizerStateChanged) {
        [self applyWindowPoint:[gesture locationInView:nil]];
    }
}

- (void)handleTap:(UITapGestureRecognizer *)gesture
{
    [self applyWindowPoint:[gesture locationInView:nil]];
}

@end

#pragma mark - Tab / action button

@interface SvcTabButton : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, assign) BOOL active;
@property (nonatomic, copy) void (^onTap)(void);
- (instancetype)initWithTitle:(NSString *)title;
- (void)setActive:(BOOL)active;
@end

@implementation SvcTabButton

- (instancetype)initWithTitle:(NSString *)title
{
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    self.layer.cornerRadius = MV(9.0);
    self.userInteractionEnabled = YES;

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.font = [UIFont systemFontOfSize:MV(14.0) weight:UIFontWeightSemibold];
    _titleLabel.userInteractionEnabled = NO;
    [self addSubview:_titleLabel];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap)];
    [self addGestureRecognizer:tap];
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

- (void)handleTap
{
    if (self.onTap) self.onTap();
}

@end

@interface SvcActionButton : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, copy) void (^onTap)(void);
- (instancetype)initWithTitle:(NSString *)title;
@end

@implementation SvcActionButton

- (instancetype)initWithTitle:(NSString *)title
{
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    self.backgroundColor = [UIColor colorWithRed:0.85 green:0.25 blue:0.25 alpha:0.12];
    self.layer.cornerRadius = MV(10.0);
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithRed:0.85 green:0.25 blue:0.25 alpha:0.35].CGColor;
    self.userInteractionEnabled = YES;

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.textColor = [UIColor colorWithRed:0.95 green:0.35 blue:0.35 alpha:1.0];
    _titleLabel.font = [UIFont systemFontOfSize:MV(15.0) weight:UIFontWeightSemibold];
    _titleLabel.textAlignment = NSTextAlignmentCenter;
    _titleLabel.userInteractionEnabled = NO;
    [self addSubview:_titleLabel];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap)];
    [self addGestureRecognizer:tap];
    return self;
}

- (void)layoutSubviews
{
    [super layoutSubviews];
    self.titleLabel.frame = self.bounds;
}

- (void)handleTap
{
    if (self.onTap) self.onTap();
}

@end

#pragma mark - Panel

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
    NSArray<SvcTabButton *> *_tabs;
    UIView *_visualPage;
    UIView *_settingsPage;
    NSArray<UIView *> *_visualControls;
    SvcToggleRow *_hideRow;
    SvcActionButton *_unloadButton;
    NSInteger _tabIndex;
    BOOL _collapsed;
    CGPoint _dragStartCenter;
    CGPoint _dragStartTouch;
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
    self.autoresizingMask = UIViewAutoresizingNone;

    _sidebar = [[UIView alloc] init];
    _sidebar.backgroundColor = [UIColor colorWithWhite:0.105 alpha:1.0];
    [self addSubview:_sidebar];

    _brand = [[UILabel alloc] init];
    _brand.text = @(OBF("Menu"));
    _brand.textColor = [UIColor colorWithWhite:1.0 alpha:0.94];
    _brand.font = [UIFont systemFontOfSize:MV(17.0) weight:UIFontWeightBold];
    _brand.userInteractionEnabled = YES;
    [_sidebar addSubview:_brand];
    [_brand addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBrandTap)]];

    CGFloat tabX = MV(10.0);
    CGFloat tabW = MV(kMVSidebarW) - MV(20.0);
    CGFloat tabH = MV(36.0);
    SvcTabButton *visualTab = [[SvcTabButton alloc] initWithTitle:@(OBF("Visuals"))];
    visualTab.frame = CGRectMake(tabX, MV(64.0), tabW, tabH);
    SvcTabButton *settingsTab = [[SvcTabButton alloc] initWithTitle:@(OBF("Settings"))];
    settingsTab.frame = CGRectMake(tabX, MV(108.0), tabW, tabH);
    __weak typeof(self) weakSelf = self;
    visualTab.onTap = ^{ [weakSelf selectTab:0]; };
    settingsTab.onTap = ^{ [weakSelf selectTab:1]; };
    _tabs = @[visualTab, settingsTab];
    [_sidebar addSubview:visualTab];
    [_sidebar addSubview:settingsTab];

    _content = [[UIView alloc] init];
    _content.backgroundColor = [UIColor clearColor];
    [self addSubview:_content];

    _header = [[UIView alloc] init];
    _header.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.04];
    _header.userInteractionEnabled = YES;
    [_content addSubview:_header];

    _headerTitle = [[UILabel alloc] init];
    _headerTitle.textColor = [UIColor colorWithWhite:1.0 alpha:0.94];
    _headerTitle.font = [UIFont systemFontOfSize:MV(17.0) weight:UIFontWeightBold];
    _headerTitle.userInteractionEnabled = NO;
    [_header addSubview:_headerTitle];

    _chevron = [[UILabel alloc] init];
    _chevron.text = @"–";
    _chevron.textAlignment = NSTextAlignmentCenter;
    _chevron.textColor = [UIColor colorWithWhite:1.0 alpha:0.55];
    _chevron.font = [UIFont systemFontOfSize:MV(19.0) weight:UIFontWeightSemibold];
    _chevron.userInteractionEnabled = NO;
    [_header addSubview:_chevron];
    // Тап по всей шапке сворачивает/разворачивает панель. Работает и когда
    // кнопка прозрачная (Hide Button): сама шапка остаётся hit-testable,
    // прозрачны только её фоны и лейблы.
    UITapGestureRecognizer *headerTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBrandTap)];
    [_header addGestureRecognizer:headerTap];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    pan.cancelsTouchesInView = NO;
    pan.delegate = self;
    [_header addGestureRecognizer:pan];

    _visualPage = [[UIView alloc] init];
    _visualPage.backgroundColor = [UIColor clearColor];
    [_content addSubview:_visualPage];

    _settingsPage = [[UIView alloc] init];
    _settingsPage.backgroundColor = [UIColor clearColor];
    _settingsPage.hidden = YES;
    [_content addSubview:_settingsPage];

    SvcToggleRow *boxRow = [[SvcToggleRow alloc] initWithTitle:@(OBF("Box")) on:svc_box_enabled];
    boxRow.onChange = ^(BOOL on) {
        svc_box_enabled = on;
        if (on) {
            svc_box_outline = false;
            svc_box_fill = false;
            svc_box_corner = false;
            svc_box_style = 0;
            svc_box_3d = false;
        }
    };

    SvcToggleRow *hpRow = [[SvcToggleRow alloc] initWithTitle:@(OBF("HP")) on:(svc_health_enabled || svc_health_bar_enabled)];
    hpRow.onChange = ^(BOOL on) {
        svc_health_enabled = on;
        svc_health_bar_enabled = on;
        svc_health_bar_outline = false;
    };

    SvcToggleRow *nameRow = [[SvcToggleRow alloc] initWithTitle:@(OBF("Name")) on:svc_name_enabled];
    nameRow.onChange = ^(BOOL on) { svc_name_enabled = on; };

    SvcToggleRow *circleRow = [[SvcToggleRow alloc] initWithTitle:@(OBF("Handcam")) on:svc_circle_enabled];
    circleRow.onChange = ^(BOOL on) { svc_circle_enabled = on; };

    SvcSliderRow *sizeRow = [[SvcSliderRow alloc] initWithTitle:@(OBF("Size")) minValue:4.0f maxValue:60.0f value:svc_circle_size format:@"%.0f"];
    sizeRow.onChange = ^(float v) { svc_circle_size = v; };

    SvcSliderRow *brightRow = [[SvcSliderRow alloc] initWithTitle:@(OBF("Brightness")) minValue:0.1f maxValue:1.0f value:svc_circle_brightness format:@"%.2f"];
    brightRow.onChange = ^(float v) { svc_circle_brightness = v; };

    SvcSliderRow *transRow = [[SvcSliderRow alloc] initWithTitle:@(OBF("Transparency")) minValue:0.0f maxValue:1.0f value:svc_circle_transparency format:@"%.2f"];
    transRow.onChange = ^(float v) { svc_circle_transparency = v; };

    _visualControls = @[boxRow, hpRow, nameRow, circleRow, sizeRow, brightRow, transRow];
    for (UIView *row in _visualControls) {
        [_visualPage addSubview:row];
    }

    _hideRow = [[SvcToggleRow alloc] initWithTitle:@(OBF("Hide Button")) on:svc_hide_button];
    _hideRow.onChange = ^(BOOL on) {
        svc_hide_button = on;
        [weakSelf setNeedsLayout];
    };
    [_settingsPage addSubview:_hideRow];

    _unloadButton = [[SvcActionButton alloc] initWithTitle:@(OBF("Unload"))];
    _unloadButton.onTap = ^{
        ServiceSetRunning(NO);
    };
    [_settingsPage addSubview:_unloadButton];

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
    } else {
        _sidebar.hidden = NO;
        _sidebar.frame = CGRectMake(0, 0, sidebarW, self.bounds.size.height);
        _brand.frame = CGRectMake(MV(16.0), MV(13.0), MV(74.0), MV(24.0));
        for (NSUInteger i = 0; i < _tabs.count; i++) {
            SvcTabButton *tab = _tabs[i];
            tab.frame = CGRectMake(MV(10.0), MV(64.0) + i * MV(44.0), sidebarW - MV(20.0), MV(36.0));
        }
        _content.frame = CGRectMake(sidebarW + 1.0, 0, panelW - sidebarW - 1.0, self.bounds.size.height);
        _header.frame = CGRectMake(0, 0, _content.bounds.size.width, headerH);
        _visualPage.frame = CGRectMake(0, headerH, _content.bounds.size.width, _content.bounds.size.height - headerH);
        _settingsPage.frame = _visualPage.frame;

        CGFloat rowX = MV(16.0);
        CGFloat rowW = _visualPage.bounds.size.width - MV(32.0);
        CGFloat y = MV(10.0);
        for (UIView *row in _visualControls) {
            CGFloat h = [row isKindOfClass:[SvcSliderRow class]] ? MV(kMVSliderRowH) : MV(kMVRowH);
            row.frame = CGRectMake(rowX, y, rowW, h);
            y += h + MV(kMVRowGap);
        }
        _hideRow.frame = CGRectMake(rowX, MV(10.0), rowW, MV(kMVRowH));
        _unloadButton.frame = CGRectMake(rowX, MV(10.0) + MV(kMVRowH + kMVRowGap), rowW, MV(42.0));
    }

    // Hide Button: свёрнутая панель полностью прозрачна (фоны clear,
    // лейблы alpha 0), но сама панель hit-testable — тап по шапке
    // по-прежнему разворачивает меню. В развёрнутом виде прозрачен
    // только лейбл Menu в сайдбаре.
    BOOL hiddenCollapsed = svc_hide_button && _collapsed;
    self.backgroundColor = hiddenCollapsed ? [UIColor clearColor] : MVPanelBackground();
    _header.backgroundColor = hiddenCollapsed ? [UIColor clearColor] : [UIColor colorWithWhite:1.0 alpha:0.04];
    _brand.alpha = svc_hide_button ? 0.0 : 1.0;
    _headerTitle.alpha = hiddenCollapsed ? 0.0 : 1.0;
    _chevron.alpha = hiddenCollapsed ? 0.0 : 1.0;

    _headerTitle.frame = CGRectMake(MV(16.0), 0, _header.bounds.size.width - MV(64.0), headerH);
    _chevron.frame = CGRectMake(_header.bounds.size.width - MV(40.0), 0, MV(32.0), headerH);
}

- (void)selectTab:(NSInteger)index
{
    _tabIndex = index;
    _visualPage.hidden = (index != 0);
    _settingsPage.hidden = (index != 1);
    _headerTitle.text = (index == 0) ? @(OBF("Visuals")) : @(OBF("Settings"));
    for (NSInteger i = 0; i < (NSInteger)_tabs.count; i++) {
        [_tabs[i] setActive:(i == index)];
    }
}

- (void)handleBrandTap
{
    [self setCollapsed:!_collapsed];
}

- (void)setCollapsed:(BOOL)collapsed
{
    if (_collapsed == collapsed) return;
    _collapsed = collapsed;

    CGPoint center = self.center;
    CGFloat height = collapsed ? MV(kMVHeaderH) : MV(kMVPanelH);
    self.bounds = CGRectMake(0, 0, MV(kMVPanelW), height);
    [self setCenterClamped:center];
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
    if (parentW >= self.bounds.size.width) {
        x = MIN(MAX(x, halfW), parentW - halfW);
    } else {
        x = parentW / 2.0;
    }
    if (parentH >= self.bounds.size.height) {
        y = MIN(MAX(y, halfH), parentH - halfH);
    } else {
        y = parentH / 2.0;
    }
    self.center = CGPointMake(x, y);
}

- (void)centerPanel
{
    UIView *parent = self.superview;
    if (!parent) return;
    [self setCenterClamped:CGPointMake(CGRectGetMidX(parent.bounds), CGRectGetMidY(parent.bounds))];
}

- (void)handlePan:(UIPanGestureRecognizer *)gesture
{
    if (!self.superview) return;

    // Синтетические HID-тачи: translationInView: врёт (телепорты и увод
    // в обратную сторону). Считаем дельту из фактических координат в окне
    // и переносим её в координаты супервью через convertPoint:fromView:.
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
    // Панель двигается только за шапку; всё остальное — контролам.
    return [touch.view isDescendantOfView:_header];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer
{
    return YES;
}

@end
