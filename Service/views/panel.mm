// tt.mm — compact UIKit service menu.

#import "panel.h"
#import "stream.h"
#import "../sources/ServiceHelper.h"
#include "obfusheader.h"

static const CGFloat kMVScale       = 0.9;
static const CGFloat kMVPanelW      = 400.0;
static const CGFloat kMVPanelH      = 400.0;
static const CGFloat kMVSidebarW    = 118.0;
static const CGFloat kMVRowH        = 42.0;
static const CGFloat kMVRowGap      = 8.0;

static inline CGFloat MV(CGFloat value) { return value * kMVScale; }

static UIColor *MVAccent(void)
{
    return [UIColor colorWithRed:0.40 green:0.48 blue:0.98 alpha:1.0];
}

static UIColor *MVPanelBackground(void)
{
    return [UIColor colorWithRed:0.075 green:0.078 blue:0.095 alpha:0.96];
}

static UIColor *MVSidebarBackground(void)
{
    return [UIColor colorWithRed:0.105 green:0.108 blue:0.132 alpha:1.0];
}

static void MVApplyVisualDefaults(void)
{
    // Only three visual features are exposed by this menu: Box, HP, Name.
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
}

#pragma mark - Toggle row

@interface MVMenuRow : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIView *track;
@property (nonatomic, strong) UIView *knob;
@property (nonatomic, assign) BOOL on;
@property (nonatomic, copy) void (^onChange)(BOOL on);
- (instancetype)initWithTitle:(NSString *)title on:(BOOL)on;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end

@implementation MVMenuRow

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

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
    _titleLabel.font = [UIFont systemFontOfSize:MV(15.0) weight:UIFontWeightMedium];
    _titleLabel.userInteractionEnabled = NO;
    [self addSubview:_titleLabel];

    _track = [[UIView alloc] init];
    _track.userInteractionEnabled = NO;
    _track.layer.cornerRadius = MV(10.0);
    [self addSubview:_track];

    _knob = [[UIView alloc] init];
    _knob.userInteractionEnabled = NO;
    _knob.backgroundColor = [UIColor whiteColor];
    _knob.layer.cornerRadius = MV(8.0);
    _knob.layer.shadowColor = [UIColor blackColor].CGColor;
    _knob.layer.shadowOpacity = 0.22f;
    _knob.layer.shadowRadius = MV(2.0);
    _knob.layer.shadowOffset = CGSizeMake(0, MV(1.0));
    [_track addSubview:_knob];

    _on = on;
    [self refreshToggleAnimated:NO];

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
    self.track.frame = CGRectMake(self.bounds.size.width - trackW - MV(14.0), (self.bounds.size.height - trackH) / 2.0, trackW, trackH);

    CGFloat knobX = self.on ? (trackW - knobSize - pad) : pad;
    self.knob.frame = CGRectMake(knobX, pad, knobSize, knobSize);
}

- (void)refreshToggleAnimated:(BOOL)animated
{
    self.track.backgroundColor = self.on ? MVAccent() : [UIColor colorWithWhite:1.0 alpha:0.16];
    CGFloat trackW = MV(38.0);
    CGFloat trackH = MV(20.0);
    CGFloat knobSize = MV(16.0);
    CGFloat pad = (trackH - knobSize) / 2.0;
    CGFloat knobX = self.on ? (trackW - knobSize - pad) : pad;

    void (^changes)(void) = ^{
        self.knob.frame = CGRectMake(knobX, pad, knobSize, knobSize);
    };
    if (animated) {
        [UIView animateWithDuration:0.16 animations:changes];
    } else {
        changes();
    }
}

- (void)setOn:(BOOL)on animated:(BOOL)animated
{
    _on = on;
    [self refreshToggleAnimated:animated];
}

- (void)handleTap
{
    self.on = !self.on;
    [self refreshToggleAnimated:YES];
    if (self.onChange) self.onChange(self.on);
}

@end

#pragma mark - Slider row

// Кастомный слайдер на UIPanGestureRecognizer: UISlider на синтетических
// HID-тачах трекинг не держит, а паны в этом процессе работают.
@interface MVMenuSliderRow : UIView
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

@implementation MVMenuSliderRow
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

    [self refreshValue];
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
    [self refreshValue];
}

- (void)refreshValue
{
    float range = self.maxValue - self.minValue;
    float ratio = range > 0 ? (self.value - self.minValue) / range : 0;
    ratio = MIN(MAX(ratio, 0), 1);
    CGFloat trackW = self.trackView.bounds.size.width;
    CGFloat knobSize = MV(16.0);
    CGFloat knobX = self.trackView.frame.origin.x + ratio * MAX(trackW - knobSize, 0);
    self.fillView.frame = CGRectMake(0, 0, knobX - self.trackView.frame.origin.x + knobSize / 2.0, self.trackView.bounds.size.height);
    self.knobView.frame = CGRectMake(knobX, (self.bounds.size.height - knobSize) / 2.0, knobSize, knobSize);
    self.valueLabel.text = [NSString stringWithFormat:_format, self.value];
}

- (void)applyLocation:(CGPoint)locationInTrack
{
    CGFloat trackW = self.trackView.bounds.size.width;
    if (trackW <= 0) return;
    float ratio = (float)MIN(MAX(locationInTrack.x / trackW, 0), 1);
    self.value = self.minValue + ratio * (self.maxValue - self.minValue);
    [self refreshValue];
    if (self.onChange) self.onChange(self.value);
}

- (void)handlePan:(UIPanGestureRecognizer *)gesture
{
    if (gesture.state == UIGestureRecognizerStateBegan || gesture.state == UIGestureRecognizerStateChanged) {
        [self applyLocation:[gesture locationInView:self.trackView]];
    }
}

- (void)handleTap:(UITapGestureRecognizer *)gesture
{
    [self applyLocation:[gesture locationInView:self.trackView]];
}

@end

#pragma mark - Tab

@interface MVMenuTab : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, assign) BOOL active;
@property (nonatomic, copy) void (^onTap)(void);
- (instancetype)initWithTitle:(NSString *)title;
- (void)setActive:(BOOL)active;
@end

@implementation MVMenuTab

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
    if (active) {
        self.backgroundColor = [MVAccent() colorWithAlphaComponent:0.20];
        self.titleLabel.textColor = MVAccent();
    } else {
        self.backgroundColor = [UIColor clearColor];
        self.titleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.58];
    }
}

- (void)handleTap
{
    if (self.onTap) self.onTap();
}

@end

#pragma mark - Action button

@interface MVMenuAction : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, copy) void (^onTap)(void);
- (instancetype)initWithTitle:(NSString *)title;
@end

@implementation MVMenuAction

- (instancetype)initWithTitle:(NSString *)title
{
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    self.backgroundColor = [UIColor colorWithRed:0.95 green:0.24 blue:0.28 alpha:0.13];
    self.layer.cornerRadius = MV(10.0);
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithRed:0.95 green:0.24 blue:0.28 alpha:0.32].CGColor;
    self.userInteractionEnabled = YES;

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.textAlignment = NSTextAlignmentCenter;
    _titleLabel.textColor = [UIColor colorWithRed:1.0 green:0.43 blue:0.46 alpha:1.0];
    _titleLabel.font = [UIFont systemFontOfSize:MV(15.0) weight:UIFontWeightSemibold];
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

#pragma mark - Menu

@interface StreamPanelView () <UIGestureRecognizerDelegate>
@end

@implementation StreamPanelView {
    UIView *_sidebar;
    UIView *_sidebarDivider;
    UIView *_content;
    UILabel *_brand;
    UIView *_collapseButton;
    UILabel *_collapseGlyph;
    NSArray<MVMenuTab *> *_tabs;
    UILabel *_header;
    UIView *_headerDivider;
    UIView *_visualPage;
    UIView *_settingsPage;
    MVMenuRow *_boxRow;
    MVMenuRow *_hpRow;
    MVMenuRow *_nameRow;
    MVMenuRow *_circleRow;
    MVMenuSliderRow *_circleSizeRow;
    MVMenuSliderRow *_circleBrightRow;
    MVMenuSliderRow *_circleTransRow;
    MVMenuAction *_unloadButton;
    UILabel *_bootBadge;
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

    CGFloat panelW = self.bounds.size.width;
    CGFloat panelH = self.bounds.size.height;
    CGFloat sidebarW = MV(kMVSidebarW);
    CGFloat contentW = panelW - sidebarW - 1.0;

    _sidebar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, sidebarW, panelH)];
    _sidebar.backgroundColor = MVSidebarBackground();
    [self addSubview:_sidebar];

    _sidebarDivider = [[UIView alloc] initWithFrame:CGRectMake(sidebarW, 0, 1.0, panelH)];
    _sidebarDivider.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    [self addSubview:_sidebarDivider];

    _content = [[UIView alloc] initWithFrame:CGRectMake(sidebarW + 1.0, 0, contentW, panelH)];
    _content.backgroundColor = [UIColor clearColor];
    [self addSubview:_content];

    _brand = [[UILabel alloc] initWithFrame:CGRectMake(MV(16.0), MV(13.0), MV(74.0), MV(24.0))];
    _brand.text = @(OBF("Menu"));
    _brand.textColor = [UIColor colorWithWhite:1.0 alpha:0.94];
    _brand.font = [UIFont systemFontOfSize:MV(17.0) weight:UIFontWeightBold];
    _brand.userInteractionEnabled = YES;
    [_sidebar addSubview:_brand];
    [_brand addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBrandTap)]];

    _collapseButton = [[UIView alloc] initWithFrame:CGRectMake(sidebarW - MV(32.0), MV(11.0), MV(22.0), MV(26.0))];
    _collapseButton.userInteractionEnabled = YES;
    [_sidebar addSubview:_collapseButton];

    _collapseGlyph = [[UILabel alloc] initWithFrame:_collapseButton.bounds];
    _collapseGlyph.text = @"–";
    _collapseGlyph.textAlignment = NSTextAlignmentCenter;
    _collapseGlyph.textColor = [UIColor colorWithWhite:1.0 alpha:0.55];
    _collapseGlyph.font = [UIFont systemFontOfSize:MV(19.0) weight:UIFontWeightSemibold];
    _collapseGlyph.userInteractionEnabled = NO;
    [_collapseButton addSubview:_collapseGlyph];
    [_collapseButton addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBrandTap)]];

    UIView *sidebarRule = [[UIView alloc] initWithFrame:CGRectMake(MV(14.0), MV(48.0), sidebarW - MV(28.0), 1.0)];
    sidebarRule.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    sidebarRule.tag = 9001;
    [_sidebar addSubview:sidebarRule];

    CGFloat tabX = MV(10.0);
    CGFloat tabW = sidebarW - MV(20.0);
    CGFloat tabH = MV(36.0);
    MVMenuTab *visualTab = [[MVMenuTab alloc] initWithTitle:@(OBF("Visuals"))];
    visualTab.frame = CGRectMake(tabX, MV(64.0), tabW, tabH);
    MVMenuTab *settingsTab = [[MVMenuTab alloc] initWithTitle:@(OBF("Settings"))];
    settingsTab.frame = CGRectMake(tabX, MV(108.0), tabW, tabH);

    __weak typeof(self) weakSelf = self;
    visualTab.onTap = ^{ [weakSelf selectTab:0]; };
    settingsTab.onTap = ^{ [weakSelf selectTab:1]; };
    _tabs = @[visualTab, settingsTab];
    [_sidebar addSubview:visualTab];
    [_sidebar addSubview:settingsTab];

    _header = [[UILabel alloc] initWithFrame:CGRectMake(MV(20.0), MV(19.0), contentW - MV(40.0), MV(28.0))];
    _header.textColor = [UIColor colorWithWhite:1.0 alpha:0.94];
    _header.font = [UIFont systemFontOfSize:MV(20.0) weight:UIFontWeightBold];
    [_content addSubview:_header];

    _headerDivider = [[UIView alloc] initWithFrame:CGRectMake(MV(20.0), MV(56.0), contentW - MV(40.0), 1.0)];
    _headerDivider.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    [_content addSubview:_headerDivider];

    _visualPage = [[UIView alloc] initWithFrame:_content.bounds];
    _visualPage.backgroundColor = [UIColor clearColor];
    [_content addSubview:_visualPage];

    _settingsPage = [[UIView alloc] initWithFrame:_content.bounds];
    _settingsPage.backgroundColor = [UIColor clearColor];
    _settingsPage.hidden = YES;
    [_content addSubview:_settingsPage];

    CGFloat rowX = MV(20.0);
    CGFloat rowW = contentW - MV(40.0);
    CGFloat rowY = MV(72.0);

    _boxRow = [[MVMenuRow alloc] initWithTitle:@(OBF("Box")) on:svc_box_enabled];
    _boxRow.frame = CGRectMake(rowX, rowY, rowW, MV(kMVRowH));
    _boxRow.onChange = ^(BOOL on) {
        svc_box_enabled = on;
        if (on) {
            svc_box_outline = false;
            svc_box_fill = false;
            svc_box_corner = false;
            svc_box_style = 0;
            svc_box_3d = false;
        }
    };
    [_visualPage addSubview:_boxRow];

    _hpRow = [[MVMenuRow alloc] initWithTitle:@(OBF("HP")) on:(svc_health_enabled || svc_health_bar_enabled)];
    _hpRow.frame = CGRectMake(rowX, rowY + MV(kMVRowH + kMVRowGap), rowW, MV(kMVRowH));
    _hpRow.onChange = ^(BOOL on) {
        svc_health_enabled = on;
        svc_health_bar_enabled = on;
        svc_health_bar_outline = false;
    };
    [_visualPage addSubview:_hpRow];

    _nameRow = [[MVMenuRow alloc] initWithTitle:@(OBF("Name")) on:svc_name_enabled];
    _nameRow.frame = CGRectMake(rowX, rowY + 2.0 * MV(kMVRowH + kMVRowGap), rowW, MV(kMVRowH));
    _nameRow.onChange = ^(BOOL on) {
        svc_name_enabled = on;
    };
    [_visualPage addSubview:_nameRow];

    _circleRow = [[MVMenuRow alloc] initWithTitle:@(OBF("Handcam")) on:svc_circle_enabled];
    _circleRow.frame = CGRectMake(rowX, rowY + 3.0 * MV(kMVRowH + kMVRowGap), rowW, MV(kMVRowH));
    _circleRow.onChange = ^(BOOL on) {
        svc_circle_enabled = on;
    };
    [_visualPage addSubview:_circleRow];

    CGFloat sliderRowH = MV(34.0);
    CGFloat sliderY = rowY + 3.0 * MV(kMVRowH + kMVRowGap) + MV(kMVRowH + 6.0);
    _circleSizeRow = [[MVMenuSliderRow alloc] initWithTitle:@(OBF("Size")) minValue:4.0f maxValue:60.0f value:svc_circle_size format:@"%.0f"];
    _circleSizeRow.frame = CGRectMake(rowX, sliderY, rowW, sliderRowH);
    _circleSizeRow.onChange = ^(float v) { svc_circle_size = v; };
    [_visualPage addSubview:_circleSizeRow];

    _circleBrightRow = [[MVMenuSliderRow alloc] initWithTitle:@(OBF("Brightness")) minValue:0.1f maxValue:1.0f value:svc_circle_brightness format:@"%.2f"];
    _circleBrightRow.frame = CGRectMake(rowX, sliderY + MV(34.0 + 6.0), rowW, sliderRowH);
    _circleBrightRow.onChange = ^(float v) { svc_circle_brightness = v; };
    [_visualPage addSubview:_circleBrightRow];

    _circleTransRow = [[MVMenuSliderRow alloc] initWithTitle:@(OBF("Transparency")) minValue:0.0f maxValue:1.0f value:svc_circle_transparency format:@"%.2f"];
    _circleTransRow.frame = CGRectMake(rowX, sliderY + 2.0 * MV(34.0 + 6.0), rowW, sliderRowH);
    _circleTransRow.onChange = ^(float v) { svc_circle_transparency = v; };
    [_visualPage addSubview:_circleTransRow];

    _unloadButton = [[MVMenuAction alloc] initWithTitle:@(OBF("Unload"))];
    _unloadButton.frame = CGRectMake(rowX, MV(78.0), rowW, MV(46.0));
    _unloadButton.onTap = ^{
        ServiceSetRunning(NO);
    };
    [_settingsPage addSubview:_unloadButton];

    _bootBadge = [[UILabel alloc] initWithFrame:CGRectMake(contentW - MV(82.0), MV(18.0), MV(62.0), MV(24.0))];
    _bootBadge.text = @(OBF("OK"));
    _bootBadge.textAlignment = NSTextAlignmentCenter;
    _bootBadge.textColor = [UIColor colorWithRed:0.35 green:0.95 blue:0.45 alpha:1.0];
    _bootBadge.backgroundColor = [UIColor colorWithRed:0.35 green:0.95 blue:0.45 alpha:0.16];
    _bootBadge.font = [UIFont systemFontOfSize:MV(12.0) weight:UIFontWeightBold];
    _bootBadge.layer.cornerRadius = MV(7.0);
    _bootBadge.layer.borderWidth = 1.0;
    _bootBadge.layer.borderColor = [UIColor colorWithRed:0.35 green:0.95 blue:0.45 alpha:0.45].CGColor;
    _bootBadge.layer.masksToBounds = YES;
    _bootBadge.userInteractionEnabled = NO;
    [_content addSubview:_bootBadge];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        StreamPanelView *strongSelf = weakSelf;
        if (!strongSelf) return;
        [UIView animateWithDuration:0.4 animations:^{
            strongSelf->_bootBadge.alpha = 0.0;
        } completion:^(BOOL finished) {
            strongSelf->_bootBadge.hidden = YES;
            strongSelf->_bootBadge.alpha = 1.0;
        }];
    });

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    pan.cancelsTouchesInView = NO;
    pan.delegate = self;
    [self addGestureRecognizer:pan];

    [self selectTab:0];
    return self;
}

- (void)selectTab:(NSInteger)index
{
    _tabIndex = index;
    _visualPage.hidden = (index != 0);
    _settingsPage.hidden = (index != 1);
    _header.text = (index == 0) ? @(OBF("Visuals")) : @(OBF("Settings"));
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

    CGRect oldFrame = self.frame;
    CGFloat panelW = MV(kMVPanelW);
    CGFloat panelH = MV(kMVPanelH);
    CGFloat sidebarW = MV(kMVSidebarW);

    if (collapsed) {
        self.bounds = CGRectMake(0, 0, sidebarW, MV(44.0));
        _sidebar.frame = self.bounds;
        _sidebarDivider.hidden = YES;
        UIView *rule = [_sidebar viewWithTag:9001];
        rule.hidden = YES;
        _brand.frame = CGRectMake(0, 0, sidebarW, MV(44.0));
        _brand.textAlignment = NSTextAlignmentCenter;
        _collapseButton.hidden = YES;
        for (MVMenuTab *tab in _tabs) tab.hidden = YES;
        _content.hidden = YES;
    } else {
        self.bounds = CGRectMake(0, 0, panelW, panelH);
        _sidebar.frame = CGRectMake(0, 0, sidebarW, panelH);
        _sidebarDivider.hidden = NO;
        UIView *rule = [_sidebar viewWithTag:9001];
        rule.hidden = NO;
        _brand.frame = CGRectMake(MV(16.0), MV(13.0), MV(74.0), MV(24.0));
        _brand.textAlignment = NSTextAlignmentLeft;
        _collapseButton.hidden = NO;
        for (MVMenuTab *tab in _tabs) tab.hidden = NO;
        _content.hidden = NO;
    }

    self.frame = CGRectMake(oldFrame.origin.x, oldFrame.origin.y, self.bounds.size.width, self.bounds.size.height);
    [self setCenterClamped:CGPointMake(CGRectGetMidX(self.frame), CGRectGetMidY(self.frame))];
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

    // Синтетические HID-тачи в HUD-процессе: translationInView: считается из
    // previousLocation тача и на этих тачах врёт (меню едет не туда).
    // Считаем дельту сами из текущих координат в окне.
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
    // Тачи, начавшиеся на слайдере, принадлежат слайдеру, а не драгу панели.
    UIView *view = touch.view;
    while (view) {
        if ([view isKindOfClass:[MVMenuSliderRow class]]) return NO;
        view = view.superview;
    }
    return YES;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer
{
    return YES;
}

@end
