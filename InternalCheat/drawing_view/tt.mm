
// ================================================================================
// t.me/imguisource_bot | t.me/ImGui_Source_FIXNEY (ImGui Source) | t.me/il2cpp_src (shit src 🧨)
// ================================================================================

//
//  Leontap • UIKit, 560 × 328

#import "esp.h"
#include "obfusheader.h"
#import "tt.h"
#import <UIKit/UIGestureRecognizerSubclass.h>
#import <math.h>
#import <stdlib.h>
#import "pw_icons.h"
#import "../sources/UIView+SecureView.h"
#import "../sources/HUDHelper.h"   // SetHUDEnabled — Unload из Misc

extern volatile bool esp_screenshot_safe;

#pragma mark - Leontap • design coordinates in points

#define PWS(v) ((CGFloat)(v))
static const CGFloat kMenuW=560, kMenuH=328, kMenuRadius=10;
static const CGFloat kBrandH=56, kSidebarW=146, kNavW=146, kNavH=33.6;
static const CGFloat kContentX=146, kContentW=414, kContentPad=8, kContentGap=7;
static const CGFloat kRowH=50, kRowGap=3.75, kRowRadius=10, kRowPad=16;
static const CGFloat kBoxSize=26, kUnloadW=134, kUnloadH=42, kPowerIcon=12;
static const CGFloat kCollapsedW=208, kCollapsedH=44;

// Resolve label and fill colours locally to this menu.
static UIFont *LTFont(CGFloat size) {
    return [UIFont fontWithName:@"ArialMT" size:size] ?: [UIFont systemFontOfSize:size];
}
static UIColor *LTColor(UIColor *dark, UIColor *light) {
    if (@available(iOS 13.0, *)) {
        return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
            return t.userInterfaceStyle == UIUserInterfaceStyleLight ? light : dark;
        }];
    }
    return dark;
}
static UIColor *PWInk(CGFloat a) {
    return LTColor([UIColor colorWithWhite:0.98 alpha:a],
                   [UIColor colorWithRed:0.129 green:0.114 blue:0.102 alpha:a]);
}
static UIColor *PWGlass(void) {
    return LTColor([UIColor colorWithRed:0.078 green:0.078 blue:0.106 alpha:0.69],
                   [UIColor colorWithRed:1 green:0.98 blue:0.94 alpha:0.86]);
}
static UIColor *PWAccent(void) { return PWInk(1); }
static UIColor *PWDanger(void) { return [UIColor colorWithRed:0.92 green:0.26 blue:0.22 alpha:1]; }
static UIColor *PWFillIdle(void) { return [UIColor colorWithWhite:0 alpha:0.063]; }
static UIColor *PWStrokeIdle(void) { return PWInk(0.53); }

#pragma mark - Иконки (PNG из макета)

// Иконки лежат в pw_icons.h как base64 PNG-экспорта Figma — форма берётся
// оттуда попиксельно, ничего не дорисовывается. Картинка идёт шаблоном:
// UIImageRenderingModeAlwaysTemplate игнорирует цвет пикселей и оставляет
// альфу, поэтому тон задаётся на месте (акцент на активном пункте,
// #EBEBF5 60% на неактивном), а форма не плывёт. Декодируем один раз на
// иконку; ключ кэша — адрес строки, в pw_icons.h это отдельные литералы.
static UIImage *PWIconImage(const char *b64) {
    static NSMutableDictionary *cache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSMutableDictionary dictionary]; });

    NSNumber *key = @((uintptr_t)b64);
    UIImage *img = cache[key];
    if (img) return img;

    NSData *data = [[NSData alloc] initWithBase64EncodedString:[NSString stringWithUTF8String:b64]
                                                       options:NSDataBase64DecodingIgnoreUnknownCharacters];
    if (!data) return nil;
    img = [[UIImage imageWithData:data] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    if (img) cache[key] = img;
    return img;
}

// Кадр иконки — макетные pt, помноженные на общую ручку масштаба. Размеры
// нод из Figma: глаз 15.5x11.5, прицел 15.5x15.5, шестерня 14x15.5,
// питание 11x12, галочка 8.75x7.
static UIImageView *PWIconView(const char *b64, CGFloat w, CGFloat h, UIColor *tint) {
    UIImageView *v = [[UIImageView alloc] initWithImage:PWIconImage(b64)];
    v.frame = CGRectMake(0, 0, PWS(w), PWS(h));
    v.contentMode = UIViewContentModeScaleAspectFit;
    v.tintColor = tint;
    v.userInteractionEnabled = NO;
    return v;
}

#pragma mark - Стекло

static UIVisualEffectView *PWBlurView(void) {
    UIVisualEffectView *v = [[UIVisualEffectView alloc]
                                initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
    v.userInteractionEnabled = NO;
    return v;
}

#pragma mark - Строка-тумблер (checkbox-row)

@interface PWCheckRow : UIView
@property (nonatomic, readonly) BOOL ltChecked;
@property (nonatomic, copy) void (^ltOnLayout)(void);
@property (nonatomic, copy) void (^onToggle)(BOOL on);
- (instancetype)initWithTitle:(NSString *)title width:(CGFloat)w on:(BOOL)on;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end

@implementation PWCheckRow {
    UIView *_box;
    UIImageView *_check;
    BOOL _on;
}

- (instancetype)initWithTitle:(NSString *)title width:(CGFloat)w on:(BOOL)on {
    self = [super initWithFrame:CGRectMake(0, 0, w, kRowH)];
    if (self) {
        _on = on;
        self.backgroundColor = PWFillIdle();
        self.layer.cornerRadius = kRowRadius;
        self.layer.borderWidth = 1.0f;
        self.layer.borderColor = PWStrokeIdle().CGColor;
        self.userInteractionEnabled = YES;

        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(60, 0, w - 120, kRowH)];
        lbl.textAlignment = NSTextAlignmentCenter;
        lbl.text = title;
        lbl.font = LTFont(20.44);
        lbl.textColor = PWInk(1);
        lbl.adjustsFontSizeToFitWidth = YES;
        lbl.minimumScaleFactor = 0.8f;
        lbl.userInteractionEnabled = NO;
        [self addSubview:lbl];

        _box = [[UIView alloc] initWithFrame:CGRectMake(27, 12, kBoxSize, kBoxSize)];
        _box.userInteractionEnabled = NO;
        [self addSubview:_box];

        // Галочка — макетная, 8.75x7 в квадрате 20x20, по центру индикатора.
        _check = PWIconView(kIconPNGCheck, 22, 20, PWInk(1));
        _check.center = CGPointMake(kBoxSize / 2.0f, kBoxSize / 2.0f);
        [_box addSubview:_check];

        [self setOn:on animated:NO];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                            action:@selector(pwTapped)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)pwTapped {
    _on = !_on;
    [self setOn:_on animated:YES];
    if (self.onToggle) self.onToggle(_on);
    if (self.ltOnLayout) self.ltOnLayout();
}

- (BOOL)ltChecked { return _on; }

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    _on = on;
    // Квадрат перекрашивается сразу, галочка появляется поверх: как в старом
    // меню, где анимировалась только отрисовка.

    if (!animated) {
        _check.alpha = on ? 1.0f : 0.0f;
        _check.transform = CGAffineTransformIdentity;
        return;
    }
    // Появление — альфа плюс короткий подъём масштаба: картинке strokeEnd
    // недоступен, а «штрих» читается так же.
    if (on) {
        _check.alpha = 0.0f;
        _check.transform = CGAffineTransformMakeScale(0.7f, 0.7f);
        [UIView animateWithDuration:0.18 delay:0.0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            self->_check.alpha = 1.0f;
            self->_check.transform = CGAffineTransformIdentity;
        } completion:nil];
    } else {
        [UIView animateWithDuration:0.15 delay:0.0 options:UIViewAnimationOptionCurveEaseIn animations:^{
            self->_check.alpha = 0.0f;
        } completion:nil];
    }
}

@end

#pragma mark - Пункт сайдбара (nav-item)

@interface PWNavItem : UIView
@property (nonatomic, copy) void (^onTap)(void);
@property (nonatomic, readonly) NSInteger index;
- (instancetype)initWithTitle:(NSString *)title index:(NSInteger)index;
- (void)setActive:(BOOL)active;
@end

@implementation PWNavItem {
    UILabel *_label;
}
- (instancetype)initWithTitle:(NSString *)title index:(NSInteger)index {
    self = [super initWithFrame:CGRectMake(0, 0, kNavW, kNavH)];
    if (self) {
        _index = index;
        _label = [[UILabel alloc] initWithFrame:self.bounds];
        _label.text = title;
        _label.textAlignment = NSTextAlignmentCenter;
        [self addSubview:_label];
        [self setActive:NO];
        [self addGestureRecognizer:[[UITapGestureRecognizer alloc]
            initWithTarget:self action:@selector(pwTapped)]];
    }
    return self;
}
- (void)pwTapped { if (self.onTap) self.onTap(); }
- (void)setActive:(BOOL)active {
    _label.font = LTFont(active ? 24.92 : 22.4);
    _label.textColor = PWInk(active ? 1 : 0.56);
}
@end

@interface PWButton : UIView
@property (nonatomic, copy) void (^onTap)(void);
@end

@implementation PWButton

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = YES;
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                            action:@selector(pwTapped)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)pwTapped {
    if (self.onTap) self.onTap();
}

@end

#pragma mark - Строка-слайдер

// Слайдера в макете нет — экрана Aim там нет вообще. Строка сделана из того
// же набора: та же коробка 149x36 r8 с заливкой 3.14% и рамкой 10.2%, тот же
// паддинг 12, тот же кегль 14. Добавлено то, без чего слайдер не слайдер:
// значение справа (13/500 #EBEBF5 60%) и дорожка 2 pt у нижнего края с
// акцентной заливкой и белой ручкой. Ручка — единственное белое пятно в
// строке, поэтому строка читается как «крутилка» без подписи «drag me».
static const CGFloat kSliderTrackY = PWS(12.0);   // от низа строки до дорожки
static const CGFloat kSliderKnob   = PWS(11.0);

@interface PWSliderRow : UIView
@property (nonatomic, copy) void (^onChange)(CGFloat value);
- (instancetype)initWithTitle:(NSString *)title
                        width:(CGFloat)w
                          min:(CGFloat)minV
                          max:(CGFloat)maxV
                        value:(CGFloat)value
                       suffix:(NSString *)suffix;
- (void)setValue:(CGFloat)value;
@end

@implementation PWSliderRow {
    UILabel *_title;
    UILabel *_valueLabel;
    UIView  *_fill;
    UIView  *_knob;
    CGFloat  _min;
    CGFloat  _max;
    CGFloat  _value;
    NSString *_suffix;
    CGFloat  _trackW;      // длина дорожки = ширина строки минус паддинги
}

- (instancetype)initWithTitle:(NSString *)title
                        width:(CGFloat)w
                          min:(CGFloat)minV
                          max:(CGFloat)maxV
                        value:(CGFloat)value
                       suffix:(NSString *)suffix {
    self = [super initWithFrame:CGRectMake(0, 0, w, kRowH)];
    if (self) {
        _min = minV;
        _max = maxV;
        _value = MIN(MAX(value, minV), maxV);
        _suffix = [suffix copy];
        _trackW = w - kRowPad * 2.0f;

        self.backgroundColor = PWFillIdle();
        self.layer.cornerRadius = kRowRadius;
        self.layer.borderWidth = 1.0f;
        self.layer.borderColor = PWStrokeIdle().CGColor;
        self.userInteractionEnabled = YES;

        _title = [[UILabel alloc] initWithFrame:CGRectMake(kRowPad, PWS(4.0),
                                                           _trackW * 0.55f, PWS(26.0))];
        _title.text = title;
        _title.font = [UIFont systemFontOfSize:PWS(18.0) weight:UIFontWeightMedium];
        _title.textColor = PWInk(1);
        _title.adjustsFontSizeToFitWidth = YES;
        _title.minimumScaleFactor = 0.8f;
        [self addSubview:_title];

        _valueLabel = [[UILabel alloc] initWithFrame:CGRectMake(kRowPad + _trackW * 0.5f, PWS(4.0),
                                                           _trackW * 0.5f, PWS(26.0))];
        _valueLabel.font = [UIFont monospacedDigitSystemFontOfSize:PWS(17.0) weight:UIFontWeightMedium];
        _valueLabel.textColor = PWInk(0.6f);
        _valueLabel.textAlignment = NSTextAlignmentRight;
        // Моноширинные цифры: без них значение дёргается на каждом шаге, потому
        // что «1» и «8» в SF разной ширины.
        [self addSubview:_valueLabel];

        CGFloat trackY = kRowH - kSliderTrackY;
        UIView *track = [[UIView alloc] initWithFrame:CGRectMake(kRowPad, trackY, _trackW, PWS(2.0))];
        track.backgroundColor = PWStrokeIdle();
        track.layer.cornerRadius = PWS(1.0);
        track.userInteractionEnabled = NO;
        [self addSubview:track];

        _fill = [[UIView alloc] initWithFrame:CGRectMake(kRowPad, trackY, 0.0f, PWS(2.0))];
        _fill.backgroundColor = PWAccent();
        _fill.layer.cornerRadius = PWS(1.0);
        _fill.userInteractionEnabled = NO;
        [self addSubview:_fill];

        _knob = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kSliderKnob, kSliderKnob)];
        _knob.backgroundColor = PWInk(1);
        _knob.layer.cornerRadius = kSliderKnob / 2.0f;
        _knob.userInteractionEnabled = NO;
        [self addSubview:_knob];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                             action:@selector(pwDragged:)];
        [self addGestureRecognizer:pan];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                            action:@selector(pwTapped:)];
        [self addGestureRecognizer:tap];

        [self applyValue];
    }
    return self;
}

- (void)pwDragged:(UIPanGestureRecognizer *)g {
    CGPoint p = [g locationInView:self];
    [self setValueFromX:p.x notify:YES];
}

- (void)pwTapped:(UITapGestureRecognizer *)g {
    [self setValueFromX:[g locationInView:self].x notify:YES];
}

- (void)setValueFromX:(CGFloat)x notify:(BOOL)notify {
    CGFloat rel = (x - kRowPad) / _trackW;
    rel = MIN(MAX(rel, 0.0f), 1.0f);
    CGFloat v = _min + rel * (_max - _min);
    if (v == _value) return;
    _value = v;
    [self applyValue];
    if (notify && self.onChange) self.onChange(v);
}

- (void)setValue:(CGFloat)value {
    _value = MIN(MAX(value, _min), _max);
    [self applyValue];
}

- (void)applyValue {
    CGFloat rel = (_max > _min) ? (_value - _min) / (_max - _min) : 0.0f;
    CGFloat x = kRowPad + rel * _trackW;
    CGFloat trackY = kRowH - kSliderTrackY;

    _fill.frame = CGRectMake(kRowPad, trackY, x - kRowPad, PWS(2.0));
    _knob.center = CGPointMake(x, trackY + PWS(1.0));
    // Значение округляется до целого только на показе: в настройку уходит
    // сырое число, иначе шаг ползунка станет ступенькой в пиксель.
    _valueLabel.text = [NSString stringWithFormat:@"%ld%@", (long)lroundf(_value),
                                             _suffix.length ? _suffix : @""];
}

@end

#pragma mark - Сетка костей

// Кости в макете не нарисованы — сетка повторяет язык строк: та же заливка
// 3.14%, та же рамка 10.2%, тот же радиус 8. Выбранная плитка заливается
// акцентом целиком, как включённый чекбокс: одно состояние — один сигнал.
// Три колонки по четыре плитки: при ширине колонки контента 181 это 46 pt на
// плитку — ровно та же ширина, что была у пунктов кости в старом меню.
static const CGFloat kChipH   = PWS(38.0);
static const CGFloat kChipGap = PWS(6.0);
static const int     kChipCols = 3;

@interface PWBoneGrid : UIView
// Отдаёт маску целиком на каждый тап: плитки теперь копятся, а не переключают
// одну. Пустая маска не отдаётся — последнюю плитку снять нельзя.
@property (nonatomic, copy) void (^onMaskChange)(NSInteger mask);
- (instancetype)initWithTitles:(NSArray<NSString *> *)titles width:(CGFloat)w mask:(NSInteger)mask;
- (void)setMask:(NSInteger)mask;
@end

@implementation PWBoneGrid {
    NSArray<UIView *>    *_chips;
    NSArray<UILabel *>   *_chipLabels;
    NSInteger             _mask;
}

- (instancetype)initWithTitles:(NSArray<NSString *> *)titles width:(CGFloat)w mask:(NSInteger)mask {
    NSInteger count = (NSInteger)titles.count;
    NSInteger rows = (count + kChipCols - 1) / kChipCols;
    CGFloat h = rows * kChipH + (rows - 1) * kChipGap;
    self = [super initWithFrame:CGRectMake(0, 0, w, h)];
    if (self) {
        _mask = mask;
        CGFloat chipW = (w - (kChipCols - 1) * kChipGap) / kChipCols;
        NSMutableArray *chips = [NSMutableArray arrayWithCapacity:count];
        NSMutableArray *labels = [NSMutableArray arrayWithCapacity:count];

        for (NSInteger i = 0; i < count; i++) {
            NSInteger col = i % kChipCols;
            NSInteger row = i / kChipCols;
            UIView *chip = [[UIView alloc] initWithFrame:CGRectMake(col * (chipW + kChipGap),
                                                                    row * (kChipH + kChipGap),
                                                                    chipW, kChipH)];
            chip.layer.cornerRadius = kRowRadius;
            chip.layer.borderWidth = 1.0f;
            chip.tag = i;
            chip.userInteractionEnabled = NO;   // тапы ловит сетка целиком
            [self addSubview:chip];

            UILabel *l = [[UILabel alloc] initWithFrame:chip.bounds];
            l.text = titles[i];
            l.font = [UIFont systemFontOfSize:PWS(17.0) weight:UIFontWeightMedium];
            l.textAlignment = NSTextAlignmentCenter;
            l.adjustsFontSizeToFitWidth = YES;
            l.minimumScaleFactor = 0.7f;
            l.userInteractionEnabled = NO;
            [chip addSubview:l];

            [chips addObject:chip];
            [labels addObject:l];
        }
        _chips = chips;
        _chipLabels = labels;
        [self setMask:mask];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                            action:@selector(pwPicked:)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)pwPicked:(UITapGestureRecognizer *)g {
    CGPoint p = [g locationInView:self];
    for (UIView *chip in _chips) {
        if (!CGRectContainsPoint(chip.frame, p)) continue;

        NSInteger mask = _mask ^ (NSInteger)(1 << chip.tag);
        // Последнюю плитку снять нельзя: аим без костей — аим, который не
        // знает, куда целиться. Тап по единственной выбранной ничего не делает.
        if (mask == 0) return;

        [self setMask:mask];
        if (self.onMaskChange) self.onMaskChange(mask);
        return;
    }
}

- (void)setMask:(NSInteger)mask {
    // Пустая маска не подсвечивает ничего: плитка светится ровно тогда, когда
    // её бит стоит.
    _mask = mask;
    for (UIView *chip in _chips) {
        BOOL on = ((mask >> chip.tag) & 1) != 0;
        chip.backgroundColor = on ? PWAccent() : PWFillIdle();
        chip.layer.borderWidth = on ? 0.0f : 1.0f;
        chip.layer.borderColor = PWStrokeIdle().CGColor;
        UILabel *l = _chipLabels[chip.tag];
        l.textColor = on ? LTColor(UIColor.blackColor, UIColor.whiteColor) : PWInk(0.72);
    }
}

@end

#pragma mark - Одиночный выбор

// Плитки как у сетки костей, но выбор ровно один: тап по плитке ставит
// только её. У костей набор копится (аим берёт ближайшую к прицелу), здесь
// выборка взаимоисключающая — «центр ИЛИ верх ИЛИ низ», поэтому сетка костей
// переиспользовать нельзя, а вид должен остаться тем же.
@interface PWRadioGrid : UIView
@property (nonatomic, copy) void (^onPick)(NSInteger index);
- (instancetype)initWithTitles:(NSArray<NSString *> *)titles width:(CGFloat)w index:(NSInteger)index;
- (void)setIndex:(NSInteger)index;
@end

@implementation PWRadioGrid {
    NSArray<UIView *>  *_chips;
    NSArray<UILabel *> *_chipLabels;
    NSInteger          _index;
}

- (instancetype)initWithTitles:(NSArray<NSString *> *)titles width:(CGFloat)w index:(NSInteger)index {
    NSInteger count = (NSInteger)titles.count;
    NSInteger rows = (count + kChipCols - 1) / kChipCols;
    CGFloat h = rows * kChipH + (rows - 1) * kChipGap;
    self = [super initWithFrame:CGRectMake(0, 0, w, h)];
    if (self) {
        _index = index;
        CGFloat chipW = (w - (kChipCols - 1) * kChipGap) / kChipCols;
        NSMutableArray *chips = [NSMutableArray arrayWithCapacity:count];
        NSMutableArray *labels = [NSMutableArray arrayWithCapacity:count];

        for (NSInteger i = 0; i < count; i++) {
            NSInteger col = i % kChipCols;
            NSInteger row = i / kChipCols;
            UIView *chip = [[UIView alloc] initWithFrame:CGRectMake(col * (chipW + kChipGap),
                                                                    row * (kChipH + kChipGap),
                                                                    chipW, kChipH)];
            chip.layer.cornerRadius = kRowRadius;
            chip.layer.borderWidth = 1.0f;
            chip.tag = i;
            chip.userInteractionEnabled = NO;   // тапы ловит сетка целиком
            [self addSubview:chip];

            UILabel *l = [[UILabel alloc] initWithFrame:chip.bounds];
            l.text = titles[i];
            l.font = [UIFont systemFontOfSize:PWS(17.0) weight:UIFontWeightMedium];
            l.textAlignment = NSTextAlignmentCenter;
            l.adjustsFontSizeToFitWidth = YES;
            l.minimumScaleFactor = 0.7f;
            l.userInteractionEnabled = NO;
            [chip addSubview:l];

            [chips addObject:chip];
            [labels addObject:l];
        }
        _chips = chips;
        _chipLabels = labels;
        [self setIndex:index];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                            action:@selector(pwRadioPicked:)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)pwRadioPicked:(UITapGestureRecognizer *)g {
    CGPoint p = [g locationInView:self];
    for (UIView *chip in _chips) {
        if (!CGRectContainsPoint(chip.frame, p)) continue;
        // Тап по уже выбранной ничего не меняет: выбор всегда непустой, иначе
        // линии было бы не из чего рисовать.
        if (chip.tag == _index) return;
        [self setIndex:chip.tag];
        if (self.onPick) self.onPick(chip.tag);
        return;
    }
}

- (void)setIndex:(NSInteger)index {
    _index = index;
    for (UIView *chip in _chips) {
        BOOL on = (chip.tag == index);
        chip.backgroundColor = on ? PWAccent() : PWFillIdle();
        chip.layer.borderWidth = on ? 0.0f : 1.0f;
        chip.layer.borderColor = PWStrokeIdle().CGColor;
        UILabel *l = _chipLabels[chip.tag];
        l.textColor = on ? LTColor(UIColor.blackColor, UIColor.whiteColor) : PWInk(0.72);
    }
}

@end

#pragma mark - Жест прокрутки

// Прокрутка только вертикальная: если палец ушёл вбок сильнее, чем вниз,
// жест проваливается — горизонтальная протяжка по контенту уходит в
// перетаскивание меню, а не в скролл.
@interface VerticalOnlyPanGestureRecognizer : UIPanGestureRecognizer
@end

@implementation VerticalOnlyPanGestureRecognizer

- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)preventedGestureRecognizer {
    return NO;
}

- (BOOL)canBePreventedByGestureRecognizer:(UIGestureRecognizer *)preventingGestureRecognizer {
    return NO;
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesMoved:touches withEvent:event];

    CGPoint velocity = [self velocityInView:self.view];
    if (self.state == UIGestureRecognizerStateBegan && fabs(velocity.x) > fabs(velocity.y)) {
        self.state = UIGestureRecognizerStateFailed;
    }
}

@end

#pragma mark - Leontap • Colour controls

// Spectrum is a view-only component. Input belongs to the enclosing control.
@interface LTSpectrum : UIView
- (void)showHue:(CGFloat)degrees sample:(UIColor *)sample;
@end

@implementation LTSpectrum {
    UIView *_ring;
}
+ (Class)layerClass { return [CAGradientLayer class]; }
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.userInteractionEnabled = NO;
        CAGradientLayer *bar = (CAGradientLayer *)self.layer;
        bar.startPoint = CGPointMake(0, .5);
        bar.endPoint = CGPointMake(1, .5);
        bar.cornerRadius = MIN(10, frame.size.height / 2);
        NSMutableArray *stops = [NSMutableArray array];
        for (NSInteger n = 0; n <= 6; n++) {
            UIColor *c = [UIColor colorWithHue:n / 6.0 saturation:1 brightness:1 alpha:1];
            [stops addObject:(__bridge id)c.CGColor];
        }
        bar.colors = stops;
        _ring = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 22, 22)];
        _ring.layer.cornerRadius = 11;
        _ring.layer.borderWidth = 2;
        _ring.layer.borderColor = UIColor.whiteColor.CGColor;
        _ring.layer.shadowColor = UIColor.blackColor.CGColor;
        _ring.layer.shadowOffset = CGSizeZero;
        _ring.layer.shadowOpacity = 0.85;
        _ring.layer.shadowRadius = 2;
        [self addSubview:_ring];
    }
    return self;
}
- (void)showHue:(CGFloat)degrees sample:(UIColor *)sample {
    _ring.center = CGPointMake(11 + (self.bounds.size.width - 22) * degrees / 360.0,
                               self.bounds.size.height / 2);
    _ring.backgroundColor = sample;
}
@end

// One independent state per row. Values stay in degrees, percent and milliseconds.
@interface LTColorRow : UIControl
@property (nonatomic, copy) NSString *caption;
@property (nonatomic) CGFloat hue, saturation, brightness, intervalMS;
@property (nonatomic) NSInteger mode;
@property (nonatomic, weak) CAShapeLayer *stroke;
@property (nonatomic, weak) CAShapeLayer *fill;
@property (nonatomic, copy) void (^refreshPanel)(LTColorRow *);
- (instancetype)initWithName:(NSString *)name hue:(CGFloat)hue;
- (UIColor *)sample;
- (void)paint;
- (void)syncAnimation;
- (void)save;
@end

@implementation LTColorRow {
    LTSpectrum *_strip;
    NSTimer *_timer;
    NSString *_preference;
}
- (instancetype)initWithName:(NSString *)name hue:(CGFloat)hue {
    if ((self = [super initWithFrame:CGRectMake(0, 0, kContentW - 2*kContentPad, kRowH)])) {
        _caption = [name stringByAppendingString:@" Color"];
        _preference = [@"Leontap.UI.color.v1." stringByAppendingString:name];
        _hue = hue;
        _saturation = _brightness = 100;
        _intervalMS = 50;
        NSArray *v = [[NSUserDefaults standardUserDefaults] arrayForKey:_preference];
        if (v.count == 5) {
            _hue = MIN(360, MAX(0, [v[0] doubleValue]));
            _saturation = MIN(100, MAX(0, [v[1] doubleValue]));
            _brightness = MIN(100, MAX(0, [v[2] doubleValue]));
            _intervalMS = MIN(100, MAX(0, [v[3] doubleValue]));
            _mode = MIN(2, MAX(0, [v[4] integerValue]));
        }
        self.layer.cornerRadius = kRowRadius;
        self.layer.borderWidth = 1;
        self.backgroundColor = PWFillIdle();
        self.isAccessibilityElement = YES;
        self.accessibilityLabel = _caption;
        self.accessibilityTraits = UIAccessibilityTraitButton;
        _strip = [[LTSpectrum alloc] initWithFrame:CGRectMake(14, 13, self.bounds.size.width-28, 24)];
        [self addSubview:_strip];
        [self paint];
    }
    return self;
}
- (void)save {
    NSArray *v = @[@(_hue), @(_saturation), @(_brightness), @(_intervalMS), @(_mode)];
    [[NSUserDefaults standardUserDefaults] setObject:v forKey:_preference];
}
- (UIColor *)sample {
    return [UIColor colorWithHue:_hue/360.0 saturation:_saturation/100.0
                      brightness:_brightness/100.0 alpha:1];
}
- (void)paint {
    UIColor *c = [self sample];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    [_strip showHue:_hue sample:c];
    self.stroke.strokeColor = c.CGColor;
    self.fill.fillColor = [c colorWithAlphaComponent:0.30].CGColor;
    [CATransaction commit];
    if (self.refreshPanel) self.refreshPanel(self);
}
- (void)syncAnimation {
    [_timer invalidate];
    _timer = nil;
    if (!_mode || !self.window || self.hidden) return;
    __weak LTColorRow *weakRow = self;
    NSTimeInterval step = MAX(1.0/60.0, _intervalMS/1000.0);
    _timer = [NSTimer timerWithTimeInterval:step repeats:YES block:^(NSTimer *timer) {
        LTColorRow *row = weakRow;
        if (!row) { [timer invalidate]; return; }
        row.hue = row.mode == 1 ? fmod(row.hue + 3, 360.0) : arc4random_uniform(3600)/10.0;
        [row paint];
    }];
    [[NSRunLoop mainRunLoop] addTimer:_timer forMode:NSRunLoopCommonModes];
}
- (void)didMoveToWindow { [super didMoveToWindow]; [self syncAnimation]; }
- (void)dealloc { [_timer invalidate]; }
@end

@interface LTPalette : UIView
@property (nonatomic, weak) LTColorRow *row;
@property (nonatomic, copy) void (^onClose)(void);
- (void)showRow:(LTColorRow *)row;
- (void)refresh;
@end

@implementation LTPalette {
    UIButton *_heading;
    UIView *_sample;
    UILabel *_hex;
    UISlider *_controls[4];
    UILabel *_readouts[4];
    LTSpectrum *_spectrum;
    UIButton *_modes[2];
}
- (UILabel *)label:(NSString *)text frame:(CGRect)frame {
    UILabel *label = [[UILabel alloc] initWithFrame:frame];
    label.text = text;
    label.textColor = PWInk(1);
    label.font = LTFont(15);
    [self addSubview:label];
    return label;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = LTColor([UIColor colorWithRed:.078 green:.078 blue:.106 alpha:.94],
                                       [UIColor colorWithRed:1 green:.98 blue:.94 alpha:.96]);
        self.layer.cornerRadius = kMenuRadius;
        self.layer.borderWidth = 1.4;
        _heading = [UIButton buttonWithType:UIButtonTypeCustom];
        _heading.frame = CGRectMake(0, 0, 225, 56);
        _heading.titleLabel.font = LTFont(21);
        [_heading setTitleColor:PWInk(1) forState:UIControlStateNormal];
        [_heading addTarget:self action:@selector(closePanel) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_heading];
        UILabel *close = [self label:@"×" frame:CGRectMake(199, 10, 23, 36)];
        close.font = LTFont(23);
        close.textColor = PWInk(.72);
        UIView *rule = [[UIView alloc] initWithFrame:CGRectMake(0, 55, 225, 1)];
        rule.backgroundColor = PWStrokeIdle();
        [self addSubview:rule];
        [self label:@"Current:" frame:CGRectMake(12, 61, 70, 24)];
        _sample = [[UIView alloc] initWithFrame:CGRectMake(83, 63, 37, 20)];
        _sample.layer.cornerRadius = 5;
        _sample.layer.borderWidth = 1;
        [self addSubview:_sample];
        _hex = [self label:@"" frame:CGRectMake(123, 61, 90, 24)];
        _hex.font = [UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightMedium];
        _hex.textAlignment = NSTextAlignmentRight;
        // Keep the touch area tall while drawing a compact thumb between labels.
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(16, 16), NO, 0);
        UIBezierPath *dot = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(1,1,14,14)];
        [UIColor.whiteColor setFill];
        [dot fill];
        [[UIColor colorWithWhite:0 alpha:0.55] setStroke];
        [dot stroke];
        UIImage *thumb = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        NSArray *titles = @[@"Hue", @"Saturation", @"Brightness", @"Speed"];
        for (int i = 0; i < 4; i++) {
            CGFloat y = 89 + i * 35;
            [self label:titles[i] frame:CGRectMake(12, y, 105, 18)];
            _readouts[i] = [self label:@"" frame:CGRectMake(117, y, 96, 18)];
            _readouts[i].textAlignment = NSTextAlignmentRight;
            _readouts[i].font = [UIFont monospacedDigitSystemFontOfSize:14 weight:UIFontWeightRegular];
            UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(12, y+10, 201, 28)];
            slider.maximumValue = i == 0 ? 360 : 100;
            slider.minimumTrackTintColor = PWInk(.94);
            slider.maximumTrackTintColor = PWInk(.22);
            if (thumb) {
                [slider setThumbImage:thumb forState:UIControlStateNormal];
                [slider setThumbImage:thumb forState:UIControlStateHighlighted];
            }
            slider.tag = i;
            slider.accessibilityLabel = titles[i];
            [slider addTarget:self action:@selector(changed:) forControlEvents:UIControlEventValueChanged];
            [slider addTarget:self action:@selector(saveState) forControlEvents:(UIControlEventTouchUpInside |
                                       UIControlEventTouchUpOutside | UIControlEventTouchCancel)];
            [self addSubview:slider];
            _controls[i] = slider;
        }
        _spectrum = [[LTSpectrum alloc] initWithFrame:CGRectMake(12, 235, 103, 80)];
        [self addSubview:_spectrum];
        UIView *pad = [[UIView alloc] initWithFrame:CGRectMake(4, 229, 115, 94)];
        [pad addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(chooseHue:)]];
        [pad addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(chooseHue:)]];
        [self addSubview:pad];
        for (int i=0; i<2; ++i) {
            UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
            b.frame = CGRectMake(119, 231 + 44*i, 101, 43);
            b.titleLabel.font = LTFont(16);
            b.tag = i+1;
            [b setTitleColor:PWInk(1) forState:UIControlStateNormal];
            [b addTarget:self action:@selector(changeMode:) forControlEvents:UIControlEventTouchUpInside];
            [self addSubview:b];
            _modes[i] = b;
        }
    }
    return self;
}
- (void)showRow:(LTColorRow *)row {
    self.row = row;
    [_heading setTitle:row.caption forState:UIControlStateNormal];
    _heading.accessibilityLabel = [@"Close " stringByAppendingString:row.caption];
    [self refresh];
}
- (void)refresh {
    LTColorRow *r = self.row;
    if (!r) return;
    UIColor *c = [r sample];
    _sample.backgroundColor = c;
    CGFloat red=0, green=0, blue=0;
    [c getRed:&red green:&green blue:&blue alpha:NULL];
    _hex.text = [NSString stringWithFormat:@"#%02X%02X%02X",
                  (unsigned)round(255*red), (unsigned)round(255*green), (unsigned)round(255*blue)];
    [_spectrum showHue:r.hue sample:c];
    CGFloat values[] = {r.hue, r.saturation, r.brightness, r.intervalMS};
    NSString *units[] = {@"°", @"%", @"%", @" ms"};
    for (int i=0; i<4; i++) {
        if (!_controls[i].tracking) _controls[i].value = values[i];
        _readouts[i].text = [NSString stringWithFormat:@"%.1f%@", (double)values[i], units[i]];
    }
    for (int i=0; i<2; ++i) {
        BOOL active = r.mode == i+1;
        NSString *title = i ? @"Random" : @"Rainbow";
        [_modes[i] setTitle:active ? [title stringByAppendingString:@" ✓"] : title forState:UIControlStateNormal];
        _modes[i].accessibilityValue = active ? @"On" : @"Off";
    }
}
- (void)saveState { [self.row save]; }
- (void)changed:(UISlider *)slider {
    LTColorRow *r = self.row;
    CGFloat value = round(slider.value * 10) / 10.0;
    switch (slider.tag) {
        case 0: r.hue = value; r.mode = 0; [r syncAnimation]; break;
        case 1: r.saturation = value; break;
        case 2: r.brightness = value; break;
        case 3: r.intervalMS = value; [r syncAnimation]; break;
    }
    [r paint];
    if (!slider.tracking) [r save];
}
- (void)chooseHue:(UIGestureRecognizer *)gesture {
    LTColorRow *r = self.row;
    CGFloat x = [gesture locationInView:_spectrum].x;
    r.hue = MIN(360.0, MAX(0.0, 360.0*(x-11)/(_spectrum.bounds.size.width-22)));
    r.mode = 0;
    [r syncAnimation];
    [r paint];
    if (gesture.state == UIGestureRecognizerStateEnded) [r save];
}
- (void)changeMode:(UIButton *)sender {
    LTColorRow *r = self.row;
    r.mode = r.mode == sender.tag ? 0 : sender.tag;
    [r syncAnimation];
    [r paint];
    [r save];
}
- (void)closePanel { if (self.onClose) self.onClose(); }
@end

#pragma mark - Меню

// This menu variant collapses to a title bar instead of hiding the view.
static __weak MenuView *ltTitleMenu;
bool PWPointIsInMenu(CGPoint point) {
    MenuView *menu = ltTitleMenu;
    if (!menu || menu.hidden || !menu.window) return false;
    return [menu pointInside:[menu convertPoint:point fromView:nil] withEvent:nil];
}

@interface MenuView () <UIGestureRecognizerDelegate>
@end

@implementation MenuView {
    UIView             *_card;
    LTPalette          *_palette;
    LTColorRow         *_boxColor, *_skeletonColor, *_snapColor;
    CGPoint             _menuCenter;
    BOOL                _hadMenuCenter;
    UIVisualEffectView *_blur;
    UIView             *_glass;
    UIView             *_sidebar;
    UILabel            *_brand;
    NSArray<PWNavItem *> *_navItems;
    UIView             *_divider;
    UIView             *_rule;
    UIButton           *_themeButton;
    BOOL                _light;
    CGSize              _lastHostSize;
    UIView             *_contentArea;
    UIView             *_visualPage;
    UIView             *_aimPage;
    UIView             *_miscPage;
    PWBoneGrid         *_boneGrid;
    PWRadioGrid         *_snapGrid;
    PWRadioGrid         *_boxStyleGrid;
    NSInteger           _tab;
    BOOL                _collapsed;
    BOOL                _panFromContent;   // протяжка началась на контенте
    UIPanGestureRecognizer *_menuPan;
    UIPanGestureRecognizer *_scrollPan;    // прокрутка колонки контента
    CGPoint             _initialTouchPoint;
    CADisplayLink      *_glideLink;        // кадры доката списка
    UIView             *_glidePage;
    CGFloat             _glideVelocity;    // pt/с, падает по кадрам
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:CGRectMake(frame.origin.x, frame.origin.y, kMenuW, kMenuH)];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        _card = [[UIView alloc] initWithFrame:self.bounds];
        _card.layer.cornerRadius = kMenuRadius;
        _card.layer.borderWidth = 1.4;
        _card.clipsToBounds = YES;
        [self addSubview:_card];
        _palette = [[LTPalette alloc] initWithFrame:CGRectMake(567, 0, 225, 328)];
        _palette.hidden = YES;
        __weak MenuView *weakMenu = self;
        _palette.onClose = ^{ [weakMenu ltClosePalette]; };
        [self addSubview:_palette];

        _blur = PWBlurView();
        _blur.frame = self.bounds;
        _blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [_card addSubview:_blur];

        _glass = [[UIView alloc] initWithFrame:self.bounds];
        _glass.backgroundColor = PWGlass();
        _glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _glass.userInteractionEnabled = NO;
        [_card addSubview:_glass];

        [self buildSidebar];
        [self buildContent];
        [self ltApplyTheme];


        _tab = -1;              // -1, чтобы первый selectTab:0 не срезался проверкой
        [self selectTab:0];

        // Перетаскивание — за любое место меню. Контент отдаёт вертикальные
        // протяжки скроллу (см. handlePan:), всё остальное двигает меню.
        // Слайдеры исключение: их тянет палец, а не меню (см. делегат).
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                             action:@selector(handlePan:)];
        pan.cancelsTouchesInView = NO;
        pan.delegate = self;
        _menuPan = pan;
        [self addGestureRecognizer:pan];

        [self showViewForCapture];
    }
    return self;
}

#pragma mark Сборка

// CALayer stores static CGColors even when the source UIColor is dynamic.
- (void)ltRefreshBorders:(UIView *)view ink:(UIColor *)ink {
    if ([view isKindOfClass:LTSpectrum.class]) return;
    if (view.layer.borderWidth > 0 && ![view isKindOfClass:PWButton.class]) {
        view.layer.borderColor = [ink colorWithAlphaComponent:((view == _card || view == _palette) ? 1 : 0.53)].CGColor;
    }
    for (UIView *child in view.subviews) {
        if (child != _blur && ![child isKindOfClass:UISlider.class]) [self ltRefreshBorders:child ink:ink];
    }
}

- (void)ltApplyTheme {
    if (@available(iOS 13.0, *)) {
        self.overrideUserInterfaceStyle = _light ? UIUserInterfaceStyleLight : UIUserInterfaceStyleDark;
    }
    _blur.effect = [UIBlurEffect effectWithStyle:(_light ? UIBlurEffectStyleLight : UIBlurEffectStyleDark)];
    UIColor *ink = _light ? [UIColor colorWithRed:0.129 green:0.114 blue:0.102 alpha:1]
                          : [UIColor colorWithWhite:0.98 alpha:1];
    [self ltRefreshBorders:self ink:ink];
    _themeButton.accessibilityLabel = _light ? @"Dark theme" : @"Light theme";
}
- (void)ltToggleTheme {
    _light = !_light;
    [self ltApplyTheme];
}

- (void)buildSidebar {
    _sidebar = [[UIView alloc] initWithFrame:CGRectMake(0,kBrandH,kSidebarW,kMenuH-kBrandH)];
    [_card addSubview:_sidebar];
    _rule = [[UIView alloc] initWithFrame:CGRectMake(0,kBrandH-1,kMenuW,2)];
    _divider = [[UIView alloc] initWithFrame:CGRectMake(kSidebarW-1,kBrandH,2,kMenuH-kBrandH)];
    for (UIView *line in @[_rule, _divider]) {
        line.backgroundColor = PWStrokeIdle();
        line.userInteractionEnabled = NO;
        [_card addSubview:line];
    }
    _themeButton = [UIButton buttonWithType:UIButtonTypeCustom];
    _themeButton.frame = CGRectMake(24,0,80,kBrandH);
    if (@available(iOS 13.0, *)) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:34
                                                                     weight:UIImageSymbolWeightLight];
        [_themeButton setImage:[UIImage systemImageNamed:@"sun.max" withConfiguration:config]
                      forState:UIControlStateNormal];
        _themeButton.tintColor = PWInk(1);
        [_themeButton addTarget:self action:@selector(ltToggleTheme) forControlEvents:UIControlEventTouchUpInside];
    } else {
        _themeButton.enabled = NO;
    }
    [_card addSubview:_themeButton];
    _brand = [[UILabel alloc] initWithFrame:CGRectMake(108,0,kMenuW-216,kBrandH)];
    _brand.text = @"Leontap IPA Overlay";
    _brand.textColor = PWInk(1);
    _brand.textAlignment = NSTextAlignmentCenter;
    _brand.font = LTFont(27.44);
    _brand.adjustsFontSizeToFitWidth = YES;
    _brand.userInteractionEnabled = YES;
    [_brand addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self
                                                                        action:@selector(toggleCollapse)]];
    [_card addSubview:_brand];
    UILabel *version = [[UILabel alloc] initWithFrame:CGRectMake(0,216,kSidebarW,36)];
    version.text = @"16.1";
    version.textAlignment = NSTextAlignmentCenter;
    version.font = LTFont(20);
    version.textColor = PWInk(1);
    [_sidebar addSubview:version];

    NSArray *titles = @[ @(OBF("Visual")), @(OBF("Aim")), @(OBF("Misc")) ];
    NSMutableArray *items = [NSMutableArray array];
    for (NSInteger i = 0; i < 3; i++) {
        PWNavItem *item = [[PWNavItem alloc] initWithTitle:titles[i] index:i];
        item.frame = CGRectMake(0, 28 - kNavH/2 + i*kNavH, kNavW, kNavH);
        __weak MenuView *weakSelf = self;
        item.onTap = ^{
            __strong MenuView *s = weakSelf;
            if (s) [s selectTab:i];
        };
        [_sidebar addSubview:item];
        [items addObject:item];
    }
    _navItems = items;
}

// The menu owns only the selection. The existing shape layers own their geometry.
- (void)ltStyleStrokes:(NSArray<CAShapeLayer *> *)strokes boxFill:(CAShapeLayer *)fill {
    NSArray<LTColorRow *> *rows = @[_boxColor, _skeletonColor, _snapColor];
    if (strokes.count != rows.count) return;
    _boxColor.fill = fill;
    for (NSUInteger i=0; i<rows.count; i++) {
        LTColorRow *row = rows[i];
        row.stroke = strokes[i];
        [row paint];
    }
}

- (LTColorRow *)ltColor:(NSString *)title hue:(CGFloat)hue inPage:(UIView *)page {
    LTColorRow *row = [[LTColorRow alloc] initWithName:title hue:hue];
    [row addTarget:self action:@selector(ltSelectColor:) forControlEvents:UIControlEventTouchUpInside];
    __weak LTPalette *panel = _palette;
    row.refreshPanel = ^(LTColorRow *sender) {
        if (panel.row == sender) [panel refresh];
    };
    [page addSubview:row];
    return row;
}

- (void)ltClosePalette {
    if (!_palette || _palette.hidden) return;
    [_palette.row save];
    _palette.row = nil;
    _palette.hidden = YES;
    _lastHostSize = CGSizeZero;
    [self ltFit];
    if (_hadMenuCenter) {
        self.center = _menuCenter;
        _hadMenuCenter = NO;
    }
}

- (void)ltSelectColor:(LTColorRow *)row {
    [self stopGlide];
    if (row == _palette.row) { [self ltClosePalette]; return; }
    if (_palette.hidden) {
        _menuCenter = self.center;
        _hadMenuCenter = YES;
    }
    [_palette.row save];
    [_palette showRow:row];
    _palette.hidden = NO;
    _lastHostSize = CGSizeZero;
    [self ltFit];
}

// Each inline choice belongs to the immediately preceding check row.
- (void)ltLayoutChoices {
    CGFloat top = 2;
    PWCheckRow *parent = nil;
    for (UIView *item in _visualPage.subviews) {
        if ([item isKindOfClass:PWCheckRow.class]) parent = (PWCheckRow *)item;
        BOOL color = [item isKindOfClass:LTColorRow.class];
        if (([item isKindOfClass:PWRadioGrid.class] || color) && parent) {
            BOOL wasHidden = item.hidden;
            item.hidden = !parent.ltChecked;
            if (color && wasHidden != item.hidden) {
                if (item.hidden && _palette.row == item) [self ltClosePalette];
                [(LTColorRow *)item syncAnimation];
            }
            if (!parent.ltOnLayout) {
                __weak MenuView *weakMenu = self;
                parent.ltOnLayout = ^{
                    MenuView *menu = weakMenu;
                    [menu stopGlide];
                    [UIView animateWithDuration:0.16 delay:0
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                         animations:^{ [menu ltLayoutChoices]; } completion:nil];
                };
            }
        }
        if (item.hidden) continue;
        CGFloat h = item.bounds.size.height;
        item.center = CGPointMake(kContentW / 2, top + h / 2);
        top += h + kRowGap;
    }
    CGRect f = _visualPage.frame;
    f.size.height = top + kContentPad;
    [self clampPage:&f];
    _visualPage.frame = f;
}

- (void)buildContent {
    _contentArea = [[UIView alloc] initWithFrame:CGRectMake(kContentX, kBrandH+1, kContentW, kMenuH-kBrandH-2)];
    _contentArea.backgroundColor = [UIColor clearColor];
    _contentArea.userInteractionEnabled = YES;
    // Страницы едут при переключении вкладки и уходят под край при прокрутке —
    // без обрезки по колонке они вылезали бы за неё.
    _contentArea.clipsToBounds = YES;
    [_card addSubview:_contentArea];

    _visualPage = [self buildVisualPage];
    [self ltLayoutChoices];
    _aimPage = [self buildAimPage];
    _miscPage = [self buildMiscPage];
    _visualPage.hidden = NO;
    _aimPage.hidden = YES;
    _miscPage.hidden = YES;
    [_contentArea addSubview:_visualPage];
    [_contentArea addSubview:_aimPage];
    [_contentArea addSubview:_miscPage];

    VerticalOnlyPanGestureRecognizer *scroll = [[VerticalOnlyPanGestureRecognizer alloc]
                                                    initWithTarget:self
                                                        action:@selector(handleScrollPan:)];
    scroll.cancelsTouchesInView = YES;
    scroll.delaysTouchesBegan = NO;
    scroll.delaysTouchesEnded = NO;
    scroll.delegate = self;
    _scrollPan = scroll;
    [_contentArea addGestureRecognizer:scroll];
}

// Шапка вкладки: заголовок 17/600 белым и подпись 12/400 #EBEBF5 60%,
// между ними 2 pt. Высота возвращается — дальше по ней считается раскладка.
- (PWCheckRow *)addRow:(NSString *)title to:(UIView *)page atY:(CGFloat)y on:(BOOL)on action:(void (^)(BOOL))action {
    PWCheckRow *row = [[PWCheckRow alloc] initWithTitle:title width:(kContentW - kContentPad * 2.0f) on:on];
    row.frame = CGRectMake(kContentPad, y, kContentW - kContentPad * 2.0f, kRowH);
    row.onToggle = action;
    [page addSubview:row];
    return row;
}

// Кнопка Unload: 110x32, заливка #FF453A 10%, рамка #FF453A, внутри иконка
// питания 12x12 и подпись 13/600 в цвет рамки, между ними 6 pt. Иконка и
// подпись центрируются как одна группа.
- (CGFloat)addUnloadTo:(UIView *)page atY:(CGFloat)y {
    PWButton *btn = [[PWButton alloc] initWithFrame:CGRectMake(kContentPad, y, kUnloadW, kUnloadH)];
    btn.backgroundColor = [PWDanger() colorWithAlphaComponent:0.102f];
    btn.layer.cornerRadius = PWS(6.0);
    btn.layer.borderWidth = 1.0f;
    btn.layer.borderColor = PWDanger().CGColor;
    // Путь тот же, что у кнопки Unload в лоадере (RootViewController.mm:36):
    // SetHUDEnabled(NO) читает pid из PID_PATH, сносит файл, постит
    // NOTIFY_DESTROY_HUD и убивает процесс игры. Меню живёт в HUD-процессе,
    // так что для него это само-выгрузка — вьюха умирает вместе с процессом.
    btn.onTap = ^{ SetHUDEnabled(NO); };
    [page addSubview:btn];

    UILabel *lbl = [[UILabel alloc] init];
    lbl.text = @(OBF("Unload"));
    lbl.font = [UIFont systemFontOfSize:PWS(13.0) weight:UIFontWeightSemibold];
    lbl.textColor = PWDanger();
    lbl.userInteractionEnabled = NO;
    CGSize fit = [lbl sizeThatFits:CGSizeMake(kUnloadW, kUnloadH)];

    CGFloat total = kPowerIcon + PWS(6.0) + fit.width;
    CGFloat x0 = floorf((kUnloadW - total) / 2.0f);

    // Иконка питания — нода 3313:40 (11x12) в макетном слоте 12x12.
    UIImageView *power = PWIconView(kIconPNGPower, kIconPNGPowerW, kIconPNGPowerH, PWDanger());
    power.center = CGPointMake(x0 + kPowerIcon / 2.0f, kUnloadH / 2.0f);
    [btn addSubview:power];

    lbl.frame = CGRectMake(x0 + kPowerIcon + PWS(6.0), 0, fit.width, kUnloadH);
    [btn addSubview:lbl];

    return kUnloadH;
}

- (UIView *)buildVisualPage {
    UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kContentW, 10.0f)];
    page.userInteractionEnabled = YES;

    CGFloat y = 2;

    // Порядок и состав — из макета, подписи сокращены с девайса: у "Box 2D" /
    // "HP" / "Weapon" убран хвост, потому что в строке уже видно, что это текст
    // (HP Text / Weapon Text), а "Box" — единственный бокс в списке.
    // Вид бокса — переключатель из четырёх плиток, как у снаплайна.
    [self addRow:@(OBF("Box")) to:page atY:y on:esp_box_enabled action:^(BOOL on) {
        esp_box_enabled = on;
        if (!on) [[NSNotificationCenter defaultCenter] postNotificationName:@"ESPClearBoxes" object:nil];
    }];
    y += kRowH + kRowGap;
    {
        CGFloat gridW = kContentW - kContentPad * 2.0f;
        _boxStyleGrid = [[PWRadioGrid alloc]
            initWithTitles:@[ @(OBF("Box")), @(OBF("Corner")), @(OBF("Ticks")), @(OBF("3D")) ]
                     width:gridW index:esp_box_style];
        _boxStyleGrid.frame = CGRectMake(kContentPad, y, gridW, _boxStyleGrid.frame.size.height);
        _boxStyleGrid.onPick = ^(NSInteger idx) { esp_box_style = (int)idx; };
        [page addSubview:_boxStyleGrid];
        _boxColor = [self ltColor:@"Box" hue:225 inPage:page];
        y += _boxStyleGrid.frame.size.height;
        y += kRowGap;
    }
    // Заливка включается и сама по себе: обводка не обязательна.
    [self addRow:@(OBF("Box Fill")) to:page atY:y on:esp_box_fill action:^(BOOL on) { esp_box_fill = on; }];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Box Outline")) to:page atY:y on:esp_box_outline action:^(BOOL on) { esp_box_outline = on; }];
    y += kRowH + kRowGap;
[self addRow:@(OBF("Team Check")) to:page atY:y on:esp_team_check         action:^(BOOL on) { esp_team_check = on; }];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Name"))       to:page atY:y on:esp_name_enabled       action:^(BOOL on) { esp_name_enabled = on; }];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("HP Text"))    to:page atY:y on:esp_health_enabled     action:^(BOOL on) { esp_health_enabled = on; }];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Skeleton"))   to:page atY:y on:esp_skeleton_enabled   action:^(BOOL on) { esp_skeleton_enabled = on; }];
    _skeletonColor = [self ltColor:@"Skeleton" hue:111 inPage:page];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Snapline"))   to:page atY:y on:esp_snapline          action:^(BOOL on) { esp_snapline = on; }];
    y += kRowH + kRowGap;
    // Откуда идёт линия. Плитки те же, что у сетки костей, но выбор один.
    _snapGrid = [[PWRadioGrid alloc] initWithTitles:@[ @(OBF("Center")), @(OBF("Top")), @(OBF("Bottom")) ]
                                             width:(kContentW - kContentPad * 2.0f)
                                             index:esp_snapline_origin];
    _snapGrid.frame = CGRectMake(kContentPad, y, kContentW - kContentPad * 2.0f,
                                 _snapGrid.frame.size.height);
    _snapGrid.onPick = ^(NSInteger idx) { esp_snapline_origin = (int)idx; };
    [page addSubview:_snapGrid];
    _snapColor = [self ltColor:@"Snapline" hue:90 inPage:page];
    y += _snapGrid.frame.size.height;
    y += kRowGap;
    // Health Bar — снова в меню: геометрия вынесена в hfs.mm и тянется из
    // рабочего старого исходника (oldsrc).
    [self addRow:@(OBF("Health Bar")) to:page atY:y on:esp_health_bar_enabled action:^(BOOL on) {
        esp_health_bar_enabled = on;
        if (!on) [[NSNotificationCenter defaultCenter] postNotificationName:@"ESPClearBoxes" object:nil];
    }];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Weapon Text")) to:page atY:y on:esp_weapon_enabled    action:^(BOOL on) { esp_weapon_enabled = on; }];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Weapon Icon")) to:page atY:y on:esp_weapon_icon_enabled action:^(BOOL on) {
        esp_weapon_icon_enabled = on;
        if (!on) [[NSNotificationCenter defaultCenter] postNotificationName:@"ESPClearBoxes" object:nil];
    }];
    y += kRowH + kRowGap;
    y += kContentPad;

    // Unload живёт только в Misc — во вкладке Visual кнопки нет.

    // Экран выше контейнера (390 против 320 в макете) — он ровно так и
    // обрезан по нижнему краю, нижняя часть уезжает под скролл.
    CGRect f = page.frame;
    f.size.height = y;
    page.frame = f;
    return page;
}

// Вкладка Aim. Экрана под неё в макете нет — собран из того же набора, что
// Visual и Misc: шапка, строки-тумблеры, плюс два контрола, которых в макете
// нет вообще (сетка костей и строки-слайдеры, см. выше). Порядок — от того,
// что крутят чаще, к тому, что трогают раз: кость, тумблеры, числа.
//
// Индексы костей — те же числа, что в AimMenuToBone (esp.mm:1822). Порядок
// пунктов здесь и порядок case там — одно и то же число: менять только парой,
// иначе подпись разъедется с костью, в которую целится аим.
- (UIView *)buildAimPage {
    UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kContentW, 10.0f)];
    page.userInteractionEnabled = YES;

    CGFloat y = 2;

    // Сетка костей: три плитки в один ряд — голова, шея, корпус. Плитки
    // копятся: держать выбранными можно несколько сразу, аим берёт из них ту,
    // что ближе всех к прицелу (SelectAimBone, esp.mm).
    // «Body» — это прежний «Chest» (Spine2, верх груди): подпись сменилась,
    // номер пункта нет, поэтому сохранённая в конфиге настройка не поехала.
    NSArray *bones = @[ @(OBF("Head")), @(OBF("Neck")), @(OBF("Body")) ];
    CGFloat gridW = kContentW - kContentPad * 2.0f;
    // Маска из конфига может не влезть в набор (набор костей менялся) — режем
    // её тут же, чтобы подсветка не врала. Пустую заменяем головой: аиму
    // нужна хотя бы одна кость, иначе наводиться некуда.
    NSInteger allBones = (NSInteger)((1 << bones.count) - 1);
    NSInteger boneMask = aimbot_bone_mask & allBones;
    if (boneMask == 0) boneMask = 1;
    aimbot_bone_mask = (int)boneMask;

    _boneGrid = [[PWBoneGrid alloc] initWithTitles:bones width:gridW mask:boneMask];
    _boneGrid.frame = CGRectMake(kContentPad, y, gridW, _boneGrid.frame.size.height);
    _boneGrid.onMaskChange = ^(NSInteger mask) { aimbot_bone_mask = (int)mask; };
    [page addSubview:_boneGrid];
    y += _boneGrid.frame.size.height;
    y += kContentGap;

    // Тумблеры. Team Check включён по умолчанию — так его и оставляем: стрелять
    // по своим в этом режиме иначе можно случайно.
    [self addRow:@(OBF("Aim"))          to:page atY:y on:aimbot_enabled       action:^(BOOL on) { aimbot_enabled = on; }];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Team Check"))   to:page atY:y on:aimbot_team_check    action:^(BOOL on) { aimbot_team_check = on; }];
    y += kRowH + kRowGap;
    // Visible Check — луч от глаза до КАЖДОЙ кости против AABB коллайдеров
    // сцены (сервис -> wnn -> vut, записи по 124 байта, обновление раз в
    // секунду). Концы луча ужаты на 0.5 м: чистый [0,1]-тест читал закрытым
    // любого, кто прижался к стене, — за это тумблер когда-то и убирали.
    // Без коллайдеров проверка открыта (fail open), аим работает как раньше.
    [self addRow:@(OBF("Visible Check")) to:page atY:y on:aimbot_visible_check action:^(BOOL on) { aimbot_visible_check = on; }];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Fov circle"))      to:page atY:y on:aimbot_fov_visible   action:^(BOOL on) { aimbot_fov_visible = on; }];
    y += kRowH + kRowGap;
    // Swap pivots — какой из двух Transform'ов крутит какую ось. В дампе оба
    // просто `Transform`, отличить их можно только на устройстве. Если камера
    // уезжает в сторону вместо поворота — это оно: ось, записанная в чужой
    // пивот, тянет одну ось через другую. Переключатель, а не пересборка.
    [self addRow:@(OBF("Swap pivots"))    to:page atY:y on:aimbot_swap_pivot    action:^(BOOL on) { aimbot_swap_pivot = on; g_ncAimReset = true; }];
    y += kRowH;
    // Knife Bot — строка без логики: сам ножевой бой в esp.mm не написан,
    // aimbot_knife_bot не читает ни один проход. Тумблер, который ничего не
    // включает, — обманка, поэтому строка убрана целиком.
    // [self addRow:@(OBF("Knife Bot"))    to:page atY:y on:aimbot_knife_bot     action:^(BOOL on) { aimbot_knife_bot = on; }];
    // y += kRowH + kRowGap;
    y += kContentGap;

    // FOV — на каком расстоянии от перекрестья аим готов брать цель, в пикселях
    // экрана. Это НЕ размер того, что нарисовано: на экране по центру стоит
    // красная точка перекрестья, а радиус отсекает цели. То же значение читает
    // NcAimbotPass (NcFovRadius), так что цифра на ползунке и ограничение аима
    // всегда одно и то же.
    PWSliderRow *fov = [[PWSliderRow alloc] initWithTitle:@(OBF("Fov"))
                                                    width:gridW
                                                      min:20.0f
                                                      max:400.0f
                                                    value:aimbot_fov
                                                   suffix:nil];
    fov.frame = CGRectMake(kContentPad, y, gridW, kRowH);
    fov.onChange = ^(CGFloat v) { aimbot_fov = v; };
    [page addSubview:fov];
    y += kRowH + kRowGap;

    // Сглаживание: 0 — доворот без сглаживания, шаг берётся целиком (так и
    // просил девайс). Дальше аим переводит это в скорость референса
    // speed = 20 - smooth и едет к цели по кадрам: чем больше значение,
    // тем медленнее. Потолок 20 — ползучее поведение, выше крутить нечего.
    PWSliderRow *smooth = [[PWSliderRow alloc] initWithTitle:@(OBF("Smooth"))
                                                       width:gridW
                                                         min:0.0f
                                                         max:20.0f
                                                       value:aimbot_smooth
                                                      suffix:nil];
    smooth.frame = CGRectMake(kContentPad, y, gridW, kRowH);
    smooth.onChange = ^(CGFloat v) { aimbot_smooth = v; };
    [page addSubview:smooth];
    y += kRowH + kRowGap;

    // Max distance — дальше скольки метров цель не брать, 0 = без ограничения.
    // Ближайший к прицелу всё равно выигрывает, крыша через всю карту —
    // больше нет.
    PWSliderRow *maxd = [[PWSliderRow alloc] initWithTitle:@(OBF("Max dist"))
                                                     width:gridW
                                                       min:0.0f
                                                       max:300.0f
                                                     value:aimbot_max_dist
                                                    suffix:nil];
    maxd.frame = CGRectMake(kContentPad, y, gridW, kRowH);
    maxd.onChange = ^(CGFloat v) { aimbot_max_dist = v; };
    [page addSubview:maxd];
    y += kRowH;
    y += kContentPad;

    CGRect f = page.frame;
    f.size.height = y;
    page.frame = f;
    return page;
}

- (UIView *)buildMiscPage {
    UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kContentW, 10.0f)];
    page.userInteractionEnabled = YES;

    CGFloat y = 2;

    // Overlay — это защита от записи экрана: флаг плюс переключение
    // secure-слоя на вьюхе оверлея (в старом меню тумблер звал
    // hideViewFromCapture у superview напрямую).
    __weak MenuView *weakSelf = self;
    [self addRow:@(OBF("Overlay")) to:page atY:y on:esp_screenshot_safe action:^(BOOL on) {
        esp_screenshot_safe = on;
        [weakSelf.superview hideViewFromCapture:on];
    }];
    y += kRowH;
    y += kContentGap;

    y += [self addUnloadTo:page atY:y];
    y += kContentPad;

    CGRect f = page.frame;
    f.size.height = y;
    page.frame = f;
    return page;
}

#pragma mark Вкладки

- (void)selectTab:(NSInteger)idx {
    UIView *page = nil;
    if (idx == 0)      page = _visualPage;
    else if (idx == 1) page = _aimPage;
    else if (idx == 2) page = _miscPage;
    [self ltClosePalette];
    if (!page || idx == _tab) return;
    [self stopGlide];       // страница уходит из-под пальца — докат ей больше не нужен

    NSInteger prev = _tab;
    UIView *oldPage = (prev == 0) ? _visualPage : (prev == 1 ? _aimPage : (prev == 2 ? _miscPage : nil));
    _tab = idx;
    for (PWNavItem *item in _navItems) [item setActive:(item.index == idx)];

    // Обе страницы — в спокойное состояние: без сдвига и без альфы, у
    // входящей прокрутка в начало. Дальше переход строится от этого.
    for (UIView *p in @[ _visualPage, _aimPage, _miscPage ]) {
        p.alpha = 1.0f;
        CGRect f = p.frame;
        f.origin.x = 0.0f;
        if (p == page) f.origin.y = 0.0f;
        p.frame = f;
    }
    _visualPage.hidden = (_visualPage != page);
    _aimPage.hidden    = (_aimPage != page);
    _miscPage.hidden   = (_miscPage != page);

    if (!oldPage) {                     // первый показ — только проявление
        [self staggerPage:page];
        return;
    }

    // Переход: уходящая уезжает в сторону списка и гаснет, входящая приходит
    // с противоположной стороны. Направление — по порядку пунктов, чтобы
    // Visual -> Misc и обратно читались как движение по списку, а не щелчок.
    CGFloat dx = PWS(14.0) * (idx > prev ? 1.0f : -1.0f);
    oldPage.hidden = NO;
    CGRect from = page.frame;
    from.origin.x = dx;
    page.frame = from;
    page.alpha = 0.0f;

    [UIView animateWithDuration:0.20 delay:0.0
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        CGRect fin = from;
        fin.origin.x = 0.0f;
        page.frame = fin;
        page.alpha = 1.0f;

        CGRect fout = oldPage.frame;
        fout.origin.x = -dx;
        oldPage.frame = fout;
        oldPage.alpha = 0.0f;
    } completion:^(BOOL finished) {
        UIView *cur = [self currentPage];
        CGRect f = oldPage.frame;
        f.origin.x = 0.0f;
        oldPage.frame = f;
        oldPage.alpha = 1.0f;
        oldPage.hidden = (oldPage != cur);
    }];

    [self staggerPage:page];
}

- (UIView *)currentPage {
    if (_tab == 0) return _visualPage;
    if (_tab == 1) return _aimPage;
    if (_tab == 2) return _miscPage;
    return nil;
}

// Содержимое страницы приходит не всё разом: шапка, подпись и строки
// проявляются со сдвигом на 25 мс друг за другом. Без этого сама страница
// ехала, а текст на ней появлялся щелчком — разнобой читался сразу.
- (void)staggerPage:(UIView *)page {
    NSArray<UIView *> *items = page.subviews;
    for (NSUInteger i = 0; i < items.count; i++) {
        UIView *v = items[i];
        if (v.hidden) continue;
        v.alpha = 0.0f;
        v.transform = CGAffineTransformMakeTranslation(0.0f, PWS(6.0));
        [UIView animateWithDuration:0.16 delay:0.025 * (NSTimeInterval)i
                            options:UIViewAnimationOptionCurveEaseOut
                         animations:^{
            v.alpha = 1.0f;
            v.transform = CGAffineTransformIdentity;
        } completion:nil];
    }
}

#pragma mark Сворачивание

- (void)ltShowMenu:(NSNotification *)note {
    if (!_collapsed && !self.hidden) return;
    self.hidden = NO;
    [self centerMenu];
    if (_collapsed) [self toggleCollapse];
}

// HUDApp posts this on a two-finger double tap off the menu; the Leontap
// variant had no listener for it, collapsing to the title bar is its toggle.
- (void)ltToggleMenu:(NSNotification *)note {
    [self toggleCollapse];
}

- (void)toggleCollapse {
    [self ltClosePalette];
    _collapsed = !_collapsed;
    BOOL c = _collapsed;
    [self stopGlide];
    NSArray *fading = @[_sidebar, _divider, _rule, _themeButton, _contentArea];
    for (UIView *v in fading) v.hidden = NO;
    [UIView animateWithDuration:0.22 delay:0 options:UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
        self.bounds = c ? CGRectMake(0,0,kCollapsedW,kCollapsedH) : CGRectMake(0,0,kMenuW,kMenuH);
        self->_card.frame = self.bounds;
        self->_brand.frame = c ? self.bounds : CGRectMake(108,0,kMenuW-216,kBrandH);
        for (UIView *v in fading) v.alpha = c ? 0 : 1;
    } completion:^(BOOL finished) {
        if (finished && self->_collapsed == c)
            for (UIView *v in fading) v.hidden = c;
    }];
}

#pragma mark Жесты

// Таскаем за любое место меню, кроме вертикальных протяжек по контенту:
// те уходят в скролл страницы, иначе меню ехало бы вместе со скроллом.
- (void)handlePan:(UIPanGestureRecognizer *)gesture {
    CGPoint touchPoint = [gesture locationInView:self.superview];
    if (gesture.state == UIGestureRecognizerStateBegan) {
        CGPoint local = [gesture locationInView:self];
        _initialTouchPoint = touchPoint;
        _panFromContent = CGRectContainsPoint(_contentArea.frame, local);
        return;
    }
    if (gesture.state == UIGestureRecognizerStateChanged) {
        CGFloat deltaX = touchPoint.x - _initialTouchPoint.x;
        CGFloat deltaY = touchPoint.y - _initialTouchPoint.y;
        if (_panFromContent && fabs(deltaY) > fabs(deltaX)) {
            gesture.state = UIGestureRecognizerStateFailed;   // это скролл, не перенос
            return;
        }
        self.center = CGPointMake(self.center.x + deltaX, self.center.y + deltaY);
        _initialTouchPoint = touchPoint;
    }
}

- (void)handleScrollPan:(UIPanGestureRecognizer *)g {
    UIView *page = [self currentPage];
    if (!page) return;

    if (g.state == UIGestureRecognizerStateBegan) {
        // Палец снова на экране — докат гасим сразу: страница стоит ровно
        // там, где её видно (кадр ведёт display link, а не анимация).
        [self stopGlide];
        return;
    }

    if (g.state == UIGestureRecognizerStateChanged) {
        CGPoint translation = [g translationInView:_contentArea];
        CGRect f = page.frame;
        f.origin.y += translation.y;
        [self clampPage:&f];
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        page.frame = f;
        [CATransaction commit];
        [g setTranslation:CGPointZero inView:_contentArea];
        return;
    }

    if (g.state == UIGestureRecognizerStateEnded || g.state == UIGestureRecognizerStateCancelled) {
        [self startGlideForPage:page velocity:[g velocityInView:_contentArea].y];
    }
}

// Крайние положения страницы: верх — 0, низ — низ страницы у нижнего края
// колонки. Короткая страница прижимается к верху.
- (void)clampPage:(CGRect *)f {
    if (f->origin.y > 0.0f) f->origin.y = 0.0f;
    CGFloat minY = _contentArea.frame.size.height - f->size.height;
    if (minY > 0.0f) minY = 0.0f;
    if (f->origin.y < minY) f->origin.y = minY;
}

// Докат после отпускания: страница едет дальше и тормозит — без него список
// останавливается как вкопанный, и это первое, что читается как «не скролл».
// Ведёт его CADisplayLink, а не одна анимация с фиксированной длительностью:
// так торможение настоящее (скорость падает по кадрам, а не по кривой к
// заранее посчитанной точке), палец ловит страницу там, где она сейчас, и
// длительность сама получается такой, какой её даёт скорость.
- (void)startGlideForPage:(UIView *)page velocity:(CGFloat)vy {
    [self stopGlide];
    if (fabs(vy) < 40.0f) return;      // это была не протяжка, а остановка пальцем

    _glidePage = page;
    _glideVelocity = vy;
    _glideLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(stepGlide:)];
    [_glideLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)stopGlide {
    [_glideLink invalidate];           // displayLink держит self, пока жив
    _glideLink = nil;
    _glidePage = nil;
    _glideVelocity = 0.0f;
}

- (void)stepGlide:(CADisplayLink *)link {
    UIView *page = _glidePage;
    if (!page || _collapsed) {
        [self stopGlide];
        return;
    }

    NSTimeInterval dt = link.targetTimestamp - link.timestamp;
    if (dt <= 0.0 || dt > 0.1) dt = 1.0 / 60.0;   // пропущенный кадр не должен двигать рывком

    CGRect f = page.frame;
    CGFloat before = f.origin.y;
    f.origin.y += _glideVelocity * (CGFloat)dt;
    [self clampPage:&f];

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    page.frame = f;
    [CATransaction commit];

    // Торможение как decelerationRateNormal у UIScrollView: 0.998 за мс.
    _glideVelocity *= (CGFloat)pow(0.998, dt * 1000.0);

    BOOL atEdge = (f.origin.y == before);
    if (atEdge || fabs(_glideVelocity) < 20.0f) [self stopGlide];
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)touch {
    // Прокрутка может начаться где угодно в колонке, включая строку-тумблер:
    // тянуть список за название функции — обычное дело. Тап по строке от
    // этого не страдает — жест отменяет касания только когда сам начался
    // (то есть после сдвига), а стоящий палец до этого не доходит.
    //
    // Слайдер — исключение для обоих жестов сразу. Его тянет палец, а не
    // список: пока строку не отсекали здесь, протяжка по дорожке уезжала
    // ещё и в прокрутку, и страница ползла вверх вместе со второй строкой.
    // Отсекать надо у обоих — у переноса меню и у скролла колонки.
    if (g == _menuPan || g == _scrollPan) {
        if ([touch.view isDescendantOfView:_palette]) return NO;
        UIView *v = touch.view;
        while (v && v != self) {
            if ([v isKindOfClass:[PWSliderRow class]]) return NO;
            v = v.superview;
        }
    }
    return YES;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}

#pragma mark Прочее

- (void)ltFit {
    if (!self.superview) return;
    CGSize size = self.superview.bounds.size;
    if (size.width <= 12 || size.height <= 12 || CGSizeEqualToSize(_lastHostSize, size)) return;
    if (_lastHostSize.width > 0) _hadMenuCenter = NO;
    _lastHostSize = size;
    BOOL stack = size.width < size.height;
    BOOL open = !_palette.hidden;
    CGFloat magnification = stack ? 1.5 : 1;
    CGFloat w = open && !stack ? 792 : kMenuW;
    CGFloat h = open && stack ? 336 + 328*magnification : kMenuH;
    CGFloat scale = MIN(1.0, MIN((size.width - 12) / w, (size.height - 12) / h));
    self.transform = CGAffineTransformMakeScale(scale, scale);
    if (!_collapsed) {
        self.bounds = CGRectMake(0,0,w,h);
        _card.frame = CGRectMake(0,0,kMenuW,kMenuH);
    }
    _palette.transform = CGAffineTransformMakeScale(magnification, magnification);
    _palette.center = stack ? CGPointMake(kMenuW/2, 336 + 164*magnification)
                            : CGPointMake(567 + 112.5, 164);
    [self centerMenu];
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    if (!_card) return [super pointInside:point withEvent:event];
    if (CGRectContainsPoint(_card.frame, point)) return YES;
    return !_palette.hidden && CGRectContainsPoint(_palette.frame, point);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self ltFit];
}

- (void)didMoveToSuperview {
    [super didMoveToSuperview];
    NSNotificationCenter *events = [NSNotificationCenter defaultCenter];
    [events removeObserver:self name:@"LTShowMenu" object:nil];
    [events removeObserver:self name:@"PWToggleMenuVisibility" object:nil];
    if (self.superview) {
        ltTitleMenu = self;
        [events addObserver:self selector:@selector(ltShowMenu:) name:@"LTShowMenu" object:nil];
        [events addObserver:self selector:@selector(ltToggleMenu:) name:@"PWToggleMenuVisibility" object:nil];
    } else if (ltTitleMenu == self) {
        ltTitleMenu = nil;
    }
    self.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    [self ltFit];
    // Меню убрали с экрана — кадры доката крутить больше некому, а display
    // link держит self, пока жив: не погасить его здесь — оставить вьюху
    // висеть в памяти до конца процесса.
    if (!self.superview) [self stopGlide];
    [self centerMenu];
}

- (void)centerMenu {
    if (self.superview) {
        self.center = CGPointMake(self.superview.bounds.size.width / 2,
                                  self.superview.bounds.size.height / 2);
    }
}

@end
