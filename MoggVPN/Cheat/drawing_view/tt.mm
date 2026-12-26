
// ================================================================================
// t.me/imguisource_bot | t.me/ImGui_Source_FIXNEY (ImGui Source) | t.me/il2cpp_src (shit src 🧨)
// ================================================================================

//
//  tt.mm — меню оверлея.
//
//  Перенесено из Figma: файл "Tavoris's team library",
//  фреймы pastaware-ios-menu — 3313:48 (Visual) и 3313:4 (Misc).
//  Числа ниже — макетные, в pt: контейнер 480x320, сайдбар 150 с паддингом
//  12, контент 181 с паддингом 16, строка-тумблер 149x36 (r8), индикатор
//  20x20 (r5). Все они умножены на kMenuScale — пропорции макетные, размер
//  меньше (на iPhone 7 в ландшафте 480x320 занимало пол-экрана).
//
//  Иконки — PNG-экспорт нод из Figma как есть, вшиты в pw_icons.h (base64)
//  и показываются шаблонными картинками: форма — пиксель из макета, тон —
//  акцент для активного пункта, #EBEBF5 60% для неактивного. Раньше здесь
//  были таблицы осевых линий из SVG-экспорта: они теряли вложенные ноды
//  (у глаза не было зрачка, у прицела рисовался лишний крест через центр) и
//  галочка шла в 1.4x. Галочка теперь макетная, 8.75x7 в квадрате 20x20.
//
//  Работают две вкладки — VISUAL и MISC, ровно те, под которые в макете есть
//  экраны. AIM в сайдбаре присутствует (как и в макете), но экрана под неё в
//  файле нет, поэтому пункт неактивен и никуда не ведёт.
//
//  Чего в макете нет, но было в старом меню и сохранено:
//   • перетаскивание — тянем за любое место меню;
//   • сворачивание — двойной тап по пустому месту; свёрнутое меню это
//     полоска с надписью t.me/pasta_ware;
//   • переключение вкладок — страница приходит сбоку и уходит в сторону,
//     а не появляется щелчком: в макете прототипа перехода нет;
//   • прокрутка контента — экран Visual в макете выше контейнера,
//     последняя строка уезжает под край, как и нарисовано. Тянуть можно за
//     любую строку, включая название функции, и после отпускания список
//     едет дальше и тормозит.
//

#import "esp.h"
#include "obfusheader.h"
#import "tt.h"
#import "pw_icons.h"
#import "../sources/UIView+SecureView.h"
#import "../sources/HUDHelper.h"   // BGSetRunning — Unload из Misc

extern volatile bool esp_screenshot_safe;

#pragma mark - Дизайн: числа из макета

// Одна ручка на всё меню: 1.0 — размер макета (480x320), 0.85 — рабочий
// (408x272). Меняются пропорционально и коробка, и шрифты, и иконки.
// Высота 272 держится рядом со старым меню (там было 270x280): на 0.70 меню
// выходило 336x224 и читалось мельче прежнего, хотя площадь та же.
static const CGFloat kMenuScale = 0.85f;
#define PWS(v) ((CGFloat)((v) * kMenuScale))

static const CGFloat kMenuW      = PWS(480.0);   // uikit-menu-container
static const CGFloat kMenuH      = PWS(320.0);   // высота экрана Visual
static const CGFloat kMenuRadius = PWS(14.0);
static const CGFloat kGlassAlpha = 0.80f;        // плотность стекла поверх блюра
static const CGFloat kSidebarW   = PWS(150.0);
static const CGFloat kSidebarPad = PWS(12.0);
static const CGFloat kNavGap     = PWS(4.0);
static const CGFloat kNavW       = PWS(126.0);
static const CGFloat kNavH       = PWS(33.0);
static const CGFloat kNavRadius  = PWS(8.0);
static const CGFloat kNavIconPad = PWS(10.0);    // паддинг пункта до иконки
static const CGFloat kNavIconGap = PWS(10.0);    // иконка -> подпись
static const CGFloat kNavIcon    = PWS(16.0);
static const CGFloat kDividerX   = PWS(224.5);   // vertical-divider
static const CGFloat kDividerH   = PWS(100.0);
static const CGFloat kContentX   = PWS(299.0);   // content-area
static const CGFloat kContentW   = PWS(181.0);
static const CGFloat kContentPad = PWS(16.0);
static const CGFloat kContentGap = PWS(12.0);    // между шапкой, списком и Unload
static const CGFloat kRowGap     = PWS(6.0);     // между строками списка
static const CGFloat kRowH       = PWS(36.0);
static const CGFloat kRowRadius  = PWS(8.0);
static const CGFloat kRowPad     = PWS(12.0);    // паддинг внутри строки
static const CGFloat kBoxSize    = PWS(20.0);    // checkbox-indicator
static const CGFloat kBoxRadius  = PWS(5.0);
static const CGFloat kUnloadW    = PWS(110.0);
static const CGFloat kUnloadH    = PWS(32.0);
static const CGFloat kPowerIcon  = PWS(12.0);    // кадр иконки питания
static const CGFloat kBrandFont  = PWS(15.0);    // подпись шапки крупнее макетной
static const CGFloat kBrandH     = PWS(20.0);    // её строка — по кеглю, не по макету
static const CGFloat kCollapsedW = PWS(150.0);   // свёрнутое меню (в макете нет)
static const CGFloat kCollapsedH = PWS(44.0);

// Цвета макета. Прозрачности — из полей opacity у заливок, не «на глаз»:
// стекло #1C1C1E 90%, заливка строки — белый 3.14%, её рамка — белый 10.2%,
// разделитель — белый 7.84%, текст — #EBEBF5, акцент — #0A84FF, Unload — #FF453A.
static UIColor *PWGlass(void)    { return [UIColor colorWithRed:0.110f green:0.110f blue:0.118f alpha:kGlassAlpha]; }
static UIColor *PWInk(CGFloat a) { return [UIColor colorWithRed:0.922f green:0.922f blue:0.961f alpha:a]; }
static UIColor *PWAccent(void)   { return [UIColor colorWithRed:0.039f green:0.518f blue:1.000f alpha:1.0f]; }
static UIColor *PWDanger(void)   { return [UIColor colorWithRed:1.000f green:0.271f blue:0.227f alpha:1.0f]; }

static UIColor *PWFillIdle(void)   { return [UIColor colorWithWhite:1.0f alpha:0.0314f]; }
static UIColor *PWStrokeIdle(void) { return [UIColor colorWithWhite:1.0f alpha:0.102f]; }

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

// Два прохода были неверными: сначала системный материал с его тонировкой,
// потом приватный _UICustomBlurEffect с обнулённым тинтом. Второй даёт
// честный гаусс, но под заливкой #1C1C1E в 90% от него остаётся десятая
// часть — панель читается простой прозрачностью, мороза не видно.
// Возврат к тому, что стояло в старом меню: системный UIBlurEffectStyleDark.
// Он и есть тот видимый мороз, к которому глаз привык; плотность панели
// держит заливка ниже, а не сам блюр.
static UIVisualEffectView *PWBlurView(void) {
    UIVisualEffectView *v = [[UIVisualEffectView alloc]
                                initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
    v.userInteractionEnabled = NO;
    return v;
}

#pragma mark - Строка-тумблер (checkbox-row)

@interface RibbonCheckRow : UIView
@property (nonatomic, copy) void (^onToggle)(BOOL on);
- (instancetype)initWithTitle:(NSString *)title width:(CGFloat)w on:(BOOL)on;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end

@implementation RibbonCheckRow {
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

        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(kRowPad, 0,
                                                                 w - kRowPad - kBoxSize - kRowPad - 4.0f,
                                                                 kRowH)];
        lbl.text = title;
        lbl.font = [UIFont systemFontOfSize:PWS(14.0) weight:UIFontWeightMedium];
        lbl.textColor = [UIColor whiteColor];
        lbl.adjustsFontSizeToFitWidth = YES;
        lbl.minimumScaleFactor = 0.8f;
        lbl.userInteractionEnabled = NO;
        [self addSubview:lbl];

        _box = [[UIView alloc] initWithFrame:CGRectMake(w - kRowPad - kBoxSize,
                                                        (kRowH - kBoxSize) / 2.0f,
                                                        kBoxSize, kBoxSize)];
        _box.layer.cornerRadius = kBoxRadius;
        _box.userInteractionEnabled = NO;
        [self addSubview:_box];

        // Галочка — макетная, 8.75x7 в квадрате 20x20, по центру индикатора.
        _check = PWIconView(kIconPNGCheck, kIconPNGCheckW, kIconPNGCheckH, [UIColor whiteColor]);
        _check.center = CGPointMake(kBoxSize / 2.0f, kBoxSize / 2.0f);
        [_box addSubview:_check];

        [self setOn:on animated:NO];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                            action:@selector(rowTapped)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)rowTapped {
    _on = !_on;
    [self setOn:_on animated:YES];
    if (self.onToggle) self.onToggle(_on);
}

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    _on = on;
    // Квадрат перекрашивается сразу, галочка появляется поверх: как в старом
    // меню, где анимировалась только отрисовка.
    _box.backgroundColor = on ? PWAccent() : PWFillIdle();
    _box.layer.borderWidth = on ? 0.0f : 1.0f;
    _box.layer.borderColor = PWStrokeIdle().CGColor;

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

@interface RibbonNavItem : UIView
@property (nonatomic, copy) void (^onTap)(void);
@property (nonatomic, readonly) NSInteger index;
- (instancetype)initWithTitle:(NSString *)title
                        image:(const char *)png
                      sizeW:(CGFloat)w
                      sizeH:(CGFloat)h
                        index:(NSInteger)index;
- (void)setActive:(BOOL)active;
@end

@implementation RibbonNavItem {
    UIImageView *_glyph;
    UILabel *_label;
}

- (instancetype)initWithTitle:(NSString *)title
                        image:(const char *)png
                      sizeW:(CGFloat)w
                      sizeH:(CGFloat)h
                        index:(NSInteger)index {
    self = [super initWithFrame:CGRectMake(0, 0, kNavW, kNavH)];
    if (self) {
        _index = index;
        self.layer.cornerRadius = kNavRadius;
        self.userInteractionEnabled = YES;

        // Слот под иконку в макете — 16x16, нода внутри него отцентрована.
        _glyph = PWIconView(png, w, h, PWInk(0.6f));
        _glyph.center = CGPointMake(kNavIconPad + kNavIcon / 2.0f, kNavH / 2.0f);
        [self addSubview:_glyph];

        _label = [[UILabel alloc] initWithFrame:CGRectMake(kNavIconPad + kNavIcon + kNavIconGap, 0,
                                                           kNavW - kNavIconPad - kNavIcon - kNavIconGap,
                                                           kNavH)];
        _label.text = title;
        _label.font = [UIFont systemFontOfSize:PWS(13.0) weight:UIFontWeightMedium];
        _label.adjustsFontSizeToFitWidth = YES;
        _label.minimumScaleFactor = 0.8f;
        _label.userInteractionEnabled = NO;
        [self addSubview:_label];

        [self setActive:NO];

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                            action:@selector(rowTapped)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)rowTapped {
    if (self.onTap) self.onTap();
}

- (void)setActive:(BOOL)active {
    // Активный пункт: заливка белым 10%, иконка акцентом, подпись белая 600.
    // Неактивный: без заливки, иконка и подпись #EBEBF5 60% весом 500.
    if (active) {
        self.backgroundColor = PWStrokeIdle();
        _glyph.tintColor = PWAccent();
        _label.font = [UIFont systemFontOfSize:PWS(13.0) weight:UIFontWeightSemibold];
        _label.textColor = [UIColor whiteColor];
    } else {
        self.backgroundColor = [UIColor clearColor];
        _glyph.tintColor = PWInk(0.6f);
        _label.font = [UIFont systemFontOfSize:PWS(13.0) weight:UIFontWeightMedium];
        _label.textColor = PWInk(0.6f);
    }
}

@end

#pragma mark - Кнопка (Unload)

@interface RibbonButton : UIView
@property (nonatomic, copy) void (^onTap)(void);
@end

@implementation RibbonButton

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = YES;
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                            action:@selector(rowTapped)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)rowTapped {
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
static const CGFloat kSliderTrackY = PWS(9.0);   // от низа строки до дорожки
static const CGFloat kSliderKnob   = PWS(11.0);

@interface RibbonSliderRow : UIView
@property (nonatomic, copy) void (^onChange)(CGFloat value);
- (instancetype)initWithTitle:(NSString *)title
                        width:(CGFloat)w
                          min:(CGFloat)minV
                          max:(CGFloat)maxV
                        value:(CGFloat)value
                       suffix:(NSString *)suffix;
- (void)setValue:(CGFloat)value;
@end

@implementation RibbonSliderRow {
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
                                                           _trackW * 0.55f, PWS(18.0))];
        _title.text = title;
        _title.font = [UIFont systemFontOfSize:PWS(14.0) weight:UIFontWeightMedium];
        _title.textColor = [UIColor whiteColor];
        _title.adjustsFontSizeToFitWidth = YES;
        _title.minimumScaleFactor = 0.8f;
        [self addSubview:_title];

        _valueLabel = [[UILabel alloc] initWithFrame:CGRectMake(kRowPad + _trackW * 0.5f, PWS(4.0),
                                                           _trackW * 0.5f, PWS(18.0))];
        _valueLabel.font = [UIFont monospacedDigitSystemFontOfSize:PWS(13.0) weight:UIFontWeightMedium];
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
        _knob.backgroundColor = [UIColor whiteColor];
        _knob.layer.cornerRadius = kSliderKnob / 2.0f;
        _knob.userInteractionEnabled = NO;
        [self addSubview:_knob];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                             action:@selector(rowDragged:)];
        [self addGestureRecognizer:pan];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self
                                                                            action:@selector(rowTapped:)];
        [self addGestureRecognizer:tap];

        [self applyValue];
    }
    return self;
}

- (void)rowDragged:(UIPanGestureRecognizer *)g {
    CGPoint p = [g locationInView:self];
    [self setValueFromX:p.x notify:YES];
}

- (void)rowTapped:(UITapGestureRecognizer *)g {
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
static const CGFloat kChipH   = PWS(30.0);
static const CGFloat kChipGap = PWS(6.0);
static const int     kChipCols = 3;

@interface RibbonPointGrid : UIView
// Отдаёт маску целиком на каждый тап: плитки теперь копятся, а не переключают
// одну. Пустая маска не отдаётся — последнюю плитку снять нельзя.
@property (nonatomic, copy) void (^onMaskChange)(NSInteger mask);
- (instancetype)initWithTitles:(NSArray<NSString *> *)titles width:(CGFloat)w mask:(NSInteger)mask;
- (void)setMask:(NSInteger)mask;
@end

@implementation RibbonPointGrid {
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
            l.font = [UIFont systemFontOfSize:PWS(12.0) weight:UIFontWeightSemibold];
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
                                                                            action:@selector(cellPicked:)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)cellPicked:(UITapGestureRecognizer *)g {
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
        l.textColor = on ? [UIColor whiteColor] : PWInk(0.6f);
    }
}

@end

#pragma mark - Одиночный выбор

// Плитки как у сетки костей, но выбор ровно один: тап по плитке ставит
// только её. У костей набор копится (аим берёт ближайшую к прицелу), здесь
// выборка взаимоисключающая — «центр ИЛИ верх ИЛИ низ», поэтому сетка костей
// переиспользовать нельзя, а вид должен остаться тем же.
@interface RibbonRadioGrid : UIView
@property (nonatomic, copy) void (^onPick)(NSInteger index);
- (instancetype)initWithTitles:(NSArray<NSString *> *)titles width:(CGFloat)w index:(NSInteger)index;
- (void)setIndex:(NSInteger)index;
@end

@implementation RibbonRadioGrid {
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
            l.font = [UIFont systemFontOfSize:PWS(12.0) weight:UIFontWeightSemibold];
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
                                                                            action:@selector(radioPicked:)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)radioPicked:(UITapGestureRecognizer *)g {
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
        l.textColor = on ? [UIColor whiteColor] : PWInk(0.6f);
    }
}

@end

#pragma mark - Жест прокрутки

// Прокрутка только вертикальная: если палец ушёл вбок сильнее, чем вниз,
// жест проваливается — горизонтальная протяжка по контенту уходит в
// перетаскивание меню, а не в скролл.
@interface VerticalPanGesture : UIPanGestureRecognizer
@end

@implementation VerticalPanGesture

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

#pragma mark - Меню

@interface RenderPanelView () <UIGestureRecognizerDelegate>
@end

@implementation RenderPanelView {
    UIVisualEffectView *_blur;
    UIView             *_glass;
    UIView             *_sidebar;
    UILabel            *_brand;
    UIButton           *_closeBtn;
    NSArray<RibbonNavItem *> *_navItems;
    UIView             *_divider;
    UIView             *_contentArea;
    UIView             *_visualPage;
    UIView             *_aimPage;
    UIView             *_miscPage;
    RibbonPointGrid         *_boneGrid;
    RibbonRadioGrid         *_snapGrid;
    RibbonRadioGrid         *_boxStyleGrid;
    NSInteger           _tab;
    BOOL                _collapsed;
    int                 _collapseGen;   // поколение анимации сворачивания
    BOOL                _panFromContent;   // протяжка началась на контенте
    BOOL                _panDecided;       // режим жеста уже выбран (drag|scroll)
    BOOL                _panIsDrag;        // жест-locked как перенос меню
    CGPoint             _panLastPoint;     // последняя точка для инкремента drag'a
    UIPanGestureRecognizer *_menuPan;
    UIPanGestureRecognizer *_scrollPan;    // прокрутка колонки контента
    CGPoint             _initialTouchPoint;
    CADisplayLink      *_glideLink;        // кадры доката списка
    UIView             *_glidePage;
    CGFloat             _glideVelocity;    // pt/с, падает по кадрам
}

- (instancetype)initWithFrame:(CGRect)frame {
    // Размер берём свой (макетный, умноженный на kMenuScale), а не тот, что
    // передал оверлей: одна ручка на всё меню.
    self = [super initWithFrame:CGRectMake(frame.origin.x, frame.origin.y, kMenuW, kMenuH)];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = kMenuRadius;
        self.layer.borderWidth = 1.0f;
        self.layer.borderColor = PWStrokeIdle().CGColor;
        self.clipsToBounds = YES;
        self.userInteractionEnabled = YES;

        _blur = PWBlurView();
        _blur.frame = self.bounds;
        _blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:_blur];

        // Стекло поверх блюра: цвет макета #1C1C1E, но не в макетные 90% —
        // на такой плотности размытие не читается (проверено на девайсе).
        _glass = [[UIView alloc] initWithFrame:self.bounds];
        _glass.backgroundColor = PWGlass();
        _glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _glass.userInteractionEnabled = NO;
        [self addSubview:_glass];

        [self buildSidebar];
        [self buildContent];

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

        [self sx_clearFlag];
    }
    return self;
}

#pragma mark Сборка

- (void)buildSidebar {
    _sidebar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kSidebarW, kMenuH)];
    _sidebar.backgroundColor = [UIColor clearColor];
    _sidebar.userInteractionEnabled = YES;
    [self addSubview:_sidebar];

    // sidebar-header: рамка 116x26 с отступом 8/6 внутри — отсюда отступ
    // слева. Кегль поднят выше макетного (11 -> 15): строка читается как
    // подпись-ватермарка, а в макетном размере на телефоне она была мельче
    // соседних подписей. Строка под кегль, а не под макетные 14 pt, иначе
    // UILabel центрует текст и он вылезает за рамку.
    CGFloat brandX = kSidebarPad + PWS(8.0);
    _brand = [[UILabel alloc] initWithFrame:CGRectMake(brandX,
                                                       kSidebarPad + (PWS(26.0) - kBrandH) / 2.0f,
                                                       kSidebarW - kSidebarPad - PWS(36.0) - brandX, kBrandH)];
    _brand.text = @(OBF("Menu"));
    _brand.font = [UIFont systemFontOfSize:kBrandFont weight:UIFontWeightSemibold];
    _brand.textColor = PWInk(0.3f);
    _brand.adjustsFontSizeToFitWidth = YES;
    _brand.minimumScaleFactor = 0.75f;
    // Ссылка на канал — единственная кнопка сворачивания меню (18.09.2026).
    // Раньше меню складывал двойной тап по пустому месту; от него отказались,
    // чтобы меню не уезжало от случайного касания. Метка — обычный UILabel,
    // касания она не ловит, пока не разрешить их явно.
    _brand.userInteractionEnabled = YES;
    [_brand addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self
                                                                        action:@selector(toggleCollapse)]];
    [_sidebar addSubview:_brand];
    // Явное закрытие: крест в шапке сайдбара. Раньше сворачивание висело
    // только на тапе по мелкой подписи — его не находили.
    _closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    _closeBtn.frame = CGRectMake(kSidebarW - kSidebarPad - PWS(28.0), kSidebarPad, PWS(28.0), PWS(28.0));
    [_closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    _closeBtn.titleLabel.font = [UIFont systemFontOfSize:PWS(17.0) weight:UIFontWeightSemibold];
    [_closeBtn setTitleColor:PWInk(0.45f) forState:UIControlStateNormal];
    [_closeBtn addTarget:self action:@selector(toggleCollapse) forControlEvents:UIControlEventTouchUpInside];
    [_sidebar addSubview:_closeBtn];

    NSArray *titles = @[ @(OBF("Visual")), @(OBF("Aim")), @(OBF("Misc")) ];
    NSMutableArray *items = [NSMutableArray array];
    for (NSInteger i = 0; i < 3; i++) {
        // Иконки — ноды макета как есть: глаз 3313:34, прицел 3313:37,
        // шестерня 3313:43. Размеры — из их кадров в Figma.
        RibbonNavItem *item = nil;
        if (i == 0) {
            item = [[RibbonNavItem alloc] initWithTitle:titles[i] image:kIconPNGEye
                                              sizeW:kIconPNGEyeW sizeH:kIconPNGEyeH index:i];
        } else if (i == 1) {
            item = [[RibbonNavItem alloc] initWithTitle:titles[i] image:kIconPNGScope
                                              sizeW:kIconPNGScopeW sizeH:kIconPNGScopeH index:i];
        } else {
            item = [[RibbonNavItem alloc] initWithTitle:titles[i] image:kIconPNGGear
                                              sizeW:kIconPNGGearW sizeH:kIconPNGGearH index:i];
        }
        item.frame = CGRectMake(kSidebarPad,
                                kSidebarPad + PWS(26.0) + kNavGap + (CGFloat)i * (kNavH + kNavGap),
                                kNavW, kNavH);
        __weak RenderPanelView *weakSelf = self;
        item.onTap = ^{
            __strong RenderPanelView *s = weakSelf;
            if (s) [s selectTab:i];
        };
        [_sidebar addSubview:item];
        [items addObject:item];
    }
    _navItems = items;

    // vertical-divider — короткая линия 1x100 от верхнего края, а не во всю
    // высоту: в макете она именно такая.
    _divider = [[UIView alloc] initWithFrame:CGRectMake(kDividerX, 0, 1.0f, kDividerH)];
    _divider.backgroundColor = [UIColor colorWithWhite:1.0f alpha:0.0784f];
    _divider.userInteractionEnabled = NO;
    [self addSubview:_divider];
}

- (void)buildContent {
    _contentArea = [[UIView alloc] initWithFrame:CGRectMake(kContentX, 0, kContentW, kMenuH)];
    _contentArea.backgroundColor = [UIColor clearColor];
    _contentArea.userInteractionEnabled = YES;
    // Страницы едут при переключении вкладки и уходят под край при прокрутке —
    // без обрезки по колонке они вылезали бы за неё.
    _contentArea.clipsToBounds = YES;
    [self addSubview:_contentArea];

    _visualPage = [self buildVisualPage];
    _aimPage = [self buildFocusPage];
    _miscPage = [self buildMiscPage];
    _visualPage.hidden = NO;
    _aimPage.hidden = YES;
    _miscPage.hidden = YES;
    [_contentArea addSubview:_visualPage];
    [_contentArea addSubview:_aimPage];
    [_contentArea addSubview:_miscPage];

    VerticalPanGesture *scroll = [[VerticalPanGesture alloc]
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
- (CGFloat)addHeader:(NSString *)title subtitle:(NSString *)subtitle to:(UIView *)page atY:(CGFloat)y {
    CGFloat w = kContentW - kContentPad * 2.0f;

    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(kContentPad, y, w, PWS(22.0))];
    t.text = title;
    t.font = [UIFont systemFontOfSize:PWS(17.0) weight:UIFontWeightSemibold];
    t.textColor = [UIColor whiteColor];
    t.adjustsFontSizeToFitWidth = YES;
    t.minimumScaleFactor = 0.8f;
    [page addSubview:t];

    UILabel *s = [[UILabel alloc] init];
    s.text = subtitle;
    s.font = [UIFont systemFontOfSize:PWS(12.0) weight:UIFontWeightRegular];
    s.textColor = PWInk(0.6f);
    s.numberOfLines = 0;
    CGSize fit = [s sizeThatFits:CGSizeMake(w, PWS(100.0))];
    s.frame = CGRectMake(kContentPad, y + PWS(24.0), w, ceilf(fit.height));
    [page addSubview:s];

    return PWS(24.0) + ceilf(fit.height);
}

- (RibbonCheckRow *)addRow:(NSString *)title to:(UIView *)page atY:(CGFloat)y on:(BOOL)on action:(void (^)(BOOL))action {
    RibbonCheckRow *row = [[RibbonCheckRow alloc] initWithTitle:title width:(kContentW - kContentPad * 2.0f) on:on];
    row.frame = CGRectMake(kContentPad, y, kContentW - kContentPad * 2.0f, kRowH);
    row.onToggle = action;
    [page addSubview:row];
    return row;
}

// Кнопка Unload: 110x32, заливка #FF453A 10%, рамка #FF453A, внутри иконка
// питания 12x12 и подпись 13/600 в цвет рамки, между ними 6 pt. Иконка и
// подпись центрируются как одна группа.
- (CGFloat)addResetRowTo:(UIView *)page atY:(CGFloat)y {
    RibbonButton *btn = [[RibbonButton alloc] initWithFrame:CGRectMake(kContentPad, y, kUnloadW, kUnloadH)];
    btn.backgroundColor = [PWDanger() colorWithAlphaComponent:0.102f];
    btn.layer.cornerRadius = PWS(6.0);
    btn.layer.borderWidth = 1.0f;
    btn.layer.borderColor = PWDanger().CGColor;
    // Путь тот же, что у кнопки Unload в лоадере (RootViewController.mm:36):
    // BGSetRunning(NO) читает pid из PID_PATH, сносит файл, постит
    // NOTIFY_DESTROY_HUD и убивает процесс игры. Меню живёт в HUD-процессе,
    // так что для него это само-выгрузка — вьюха умирает вместе с процессом.
    btn.onTap = ^{ BGSetRunning(NO); };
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

    CGFloat y = kContentPad;
    y += [self addHeader:@(OBF("Visual"))
                subtitle:@(OBF("Fsdfksjkdf jgkjsdf fk"))
                      to:page atY:y];
    y += kContentGap;

    // Порядок и состав — из макета, подписи сокращены с девайса: у "Box 2D" /
    // "HP" / "Weapon" убран хвост, потому что в строке уже видно, что это текст
    // (HP Text / Weapon Text), а "Box" — единственный бокс в списке.
    // Вид бокса — переключатель из четырёх плиток, как у снаплайна.
    [self addRow:@(OBF("Box")) to:page atY:y on:esp_box_enabled action:^(BOOL on) {
        esp_box_enabled = on;
        if (!on) [[NSNotificationCenter defaultCenter] postNotificationName:@(OBF("sess.clear")) object:nil];
    }];
    y += kRowH + kRowGap;
    {
        CGFloat gridW = kContentW - kContentPad * 2.0f;
        _boxStyleGrid = [[RibbonRadioGrid alloc]
            initWithTitles:@[ @(OBF("Box")), @(OBF("Corner")), @(OBF("Ticks")), @(OBF("3D")) ]
                     width:gridW index:esp_box_style];
        _boxStyleGrid.frame = CGRectMake(kContentPad, y, gridW, _boxStyleGrid.frame.size.height);
        _boxStyleGrid.onPick = ^(NSInteger idx) { esp_box_style = (int)idx; };
        [page addSubview:_boxStyleGrid];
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
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Snapline"))   to:page atY:y on:esp_snapline          action:^(BOOL on) { esp_snapline = on; }];
    y += kRowH + kRowGap;
    // Откуда идёт линия. Плитки те же, что у сетки костей, но выбор один.
    _snapGrid = [[RibbonRadioGrid alloc] initWithTitles:@[ @(OBF("Center")), @(OBF("Top")), @(OBF("Bottom")) ]
                                             width:(kContentW - kContentPad * 2.0f)
                                             index:esp_snapline_origin];
    _snapGrid.frame = CGRectMake(kContentPad, y, kContentW - kContentPad * 2.0f,
                                 _snapGrid.frame.size.height);
    _snapGrid.onPick = ^(NSInteger idx) { esp_snapline_origin = (int)idx; };
    [page addSubview:_snapGrid];
    y += _snapGrid.frame.size.height;
    y += kRowGap;
    // Health Bar — снова в меню: геометрия вынесена в hfs.mm и тянется из
    // рабочего старого исходника (oldsrc).
    [self addRow:@(OBF("Health Bar")) to:page atY:y on:esp_health_bar_enabled action:^(BOOL on) {
        esp_health_bar_enabled = on;
        if (!on) [[NSNotificationCenter defaultCenter] postNotificationName:@(OBF("sess.clear")) object:nil];
    }];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Weapon Text")) to:page atY:y on:esp_weapon_enabled    action:^(BOOL on) { esp_weapon_enabled = on; }];
    y += kRowH + kRowGap;
    [self addRow:@(OBF("Weapon Icon")) to:page atY:y on:esp_weapon_icon_enabled action:^(BOOL on) {
        esp_weapon_icon_enabled = on;
        if (!on) [[NSNotificationCenter defaultCenter] postNotificationName:@(OBF("sess.clear")) object:nil];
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
- (UIView *)buildFocusPage {
    UIView *page = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kContentW, 10.0f)];
    page.userInteractionEnabled = YES;

    CGFloat y = kContentPad;
    y += [self addHeader:@(OBF("Aim"))
                subtitle:@(OBF("Target bone, filters and smoothing"))
                      to:page atY:y];
    y += kContentGap;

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

    _boneGrid = [[RibbonPointGrid alloc] initWithTitles:bones width:gridW mask:boneMask];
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
    RibbonSliderRow *fov = [[RibbonSliderRow alloc] initWithTitle:@(OBF("Fov"))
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
    RibbonSliderRow *smooth = [[RibbonSliderRow alloc] initWithTitle:@(OBF("Smooth"))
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
    RibbonSliderRow *maxd = [[RibbonSliderRow alloc] initWithTitle:@(OBF("Max dist"))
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

    CGFloat y = kContentPad;
    y += [self addHeader:@(OBF("Miscellaneous"))
                subtitle:@(OBF("System and utility parameters"))
                      to:page atY:y];
    y += kContentGap;

    // Overlay — это защита от записи экрана: флаг плюс переключение
    // secure-слоя на вьюхе оверлея (в старом меню тумблер звал
    // sx_setFlag у superview напрямую).
    __weak RenderPanelView *weakSelf = self;
    [self addRow:@(OBF("Overlay")) to:page atY:y on:esp_screenshot_safe action:^(BOOL on) {
        esp_screenshot_safe = on;
        [weakSelf.superview sx_setFlag:on];
    }];
    y += kRowH;
    y += kContentGap;

    y += [self addResetRowTo:page atY:y];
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
    if (!page || idx == _tab) return;
    [self stopGlide];       // страница уходит из-под пальца — докат ей больше не нужен

    NSInteger prev = _tab;
    UIView *oldPage = (prev == 0) ? _visualPage : (prev == 1 ? _aimPage : (prev == 2 ? _miscPage : nil));
    _tab = idx;
    for (RibbonNavItem *item in _navItems) [item setActive:(item.index == idx)];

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

// В макете нет ни шапки, ни стрелки, поэтому сворачивание повешено на ссылку
// в шапке сайдбара — единственный элемент меню, который нечего больше делать
// (18.09.2026). В свёрнутом виде остаётся полоска с той же надписью по центру,
// и тап по ней разворачивает меню обратно: ссылка остаётся на экране в обоих
// состояниях, поэтому выход из свёрнутого вида всегда под пальцем.
- (void)toggleCollapse {
    _collapsed = !_collapsed;
    BOOL c = _collapsed;
    // Поколение анимации: быстрый повторный тап обозвал бы completion от
    // ВЧЕРАШНЕГО сворачивания, и тот спрятал бы тело уже развёрнутого меню —
    // отсюда «через раз работает». Финал применяем только если поколение
    // ещё свежее и состояние не успело переключиться снова.
    int gen = ++_collapseGen;

    CGRect f = self.frame;
    CGSize target = c ? CGSizeMake(kCollapsedW, kCollapsedH) : CGSizeMake(kMenuW, kMenuH);
    CGRect box = CGRectMake(CGRectGetMidX(f) - target.width / 2.0f,
                            CGRectGetMidY(f) - target.height / 2.0f,
                            target.width, target.height);

    NSArray *fading = @[ _divider, _contentArea, _closeBtn ];
    if (!c) {
        for (UIView *v in fading) v.hidden = NO;
        for (RibbonNavItem *item in _navItems) item.hidden = NO;
    }

    _brand.textAlignment = c ? NSTextAlignmentCenter : NSTextAlignmentLeft;
    CGFloat brandX = kSidebarPad + PWS(8.0);
    CGRect brandBox = c ? CGRectMake(0, (kCollapsedH - kBrandH) / 2.0f, kCollapsedW, kBrandH)
                        : CGRectMake(brandX, kSidebarPad + (PWS(26.0) - kBrandH) / 2.0f,
                                     kSidebarW - kSidebarPad - PWS(36.0) - brandX, kBrandH);

    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.22 animations:^{
        self.frame = box;
        _brand.frame = brandBox;
        for (UIView *v in fading) v.alpha = c ? 0.0f : 1.0f;
        for (RibbonNavItem *item in _navItems) item.alpha = c ? 0.0f : 1.0f;
    } completion:^(BOOL finished) {
        (void)finished;
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || gen != strongSelf->_collapseGen) return;
        if (c) {
            for (UIView *v in fading) v.hidden = YES;
            for (RibbonNavItem *item in strongSelf->_navItems) item.hidden = YES;
        } else {
            for (UIView *v in fading) { v.hidden = NO; v.alpha = 1.0f; }
            for (RibbonNavItem *item in strongSelf->_navItems) { item.hidden = NO; item.alpha = 1.0f; }
        }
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
        _panLastPoint = touchPoint;
        _panFromContent = CGRectContainsPoint(_contentArea.frame, local);
        // Вне контента — сразу перенос. Из контента режиму даём выбраться по
        // КУМУЛЯТИВНОМУ смещению от старта: раньше сравнение шло по мелким
        // инкрементам между событиями, режим прыгал прямо на ходу, и меню
        // дёргалось между переносом и скроллом («багается» при таскании).
        _panDecided = !_panFromContent;
        _panIsDrag = !_panFromContent;
        if (_panIsDrag) { _scrollPan.enabled = NO; [self stopGlide]; }
        return;
    }
    if (gesture.state == UIGestureRecognizerStateEnded || gesture.state == UIGestureRecognizerStateCancelled) {
        _scrollPan.enabled = YES;
        _panIsDrag = NO;
        _panDecided = NO;
        return;
    }
    if (gesture.state != UIGestureRecognizerStateChanged) return;
    if (!_panDecided) {
        CGFloat totalX = touchPoint.x - _initialTouchPoint.x;
        CGFloat totalY = touchPoint.y - _initialTouchPoint.y;
        if (fabs(totalX) < 10.0 && fabs(totalY) < 10.0) return;
        _panDecided = YES;
        if (fabs(totalX) > fabs(totalY)) {
            _panIsDrag = YES;
            _scrollPan.enabled = NO;
            [self stopGlide];
        } else {
            gesture.state = UIGestureRecognizerStateFailed;   // это скролл, не перенос
            return;
        }
    }
    if (_panIsDrag) {
        CGFloat dx = touchPoint.x - _panLastPoint.x;
        CGFloat dy = touchPoint.y - _panLastPoint.y;
        self.center = CGPointMake(self.center.x + dx, self.center.y + dy);
        _panLastPoint = touchPoint;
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
        // Пока меню таскают, скролл не докатываем: жест был отменён нами.
        if (_panIsDrag) { [self stopGlide]; return; }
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
        UIView *v = touch.view;
        while (v && v != self) {
            if ([v isKindOfClass:[RibbonSliderRow class]]) return NO;
            v = v.superview;
        }
    }
    return YES;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}

#pragma mark Прочее

- (void)didMoveToSuperview {
    [super didMoveToSuperview];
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
