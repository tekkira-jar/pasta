
//
//  RootViewController.mm
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

// Декой-экран лоадера: обычный калькулятор — приложение, которым пользуются
// каждый день и которое никто не станет разглядывать. Оно полностью рабочее
// (цифры, операции, AC), поэтому при случайном открытии выглядит именно как
// калькулятор. Раскладка считается в layoutSubviews от фактического размера
// экрана: на iPad сетка широкая, кнопки крупные, в портрете и ландшафте
// калькулятор центрируется и не разъезжается.
//
// Старт оверлея скрытный: если в примере есть цифры 1, 9 и 3 (в любом
// порядке — хоть число 193, хоть 19 + 3), HUD включается/выключается, экран
// при этом никак не меняется. Запасной вариант — двойной тап тремя пальцами.

#import <notify.h>
#import <QuartzCore/QuartzCore.h>

#import "HUDHelper.h"
#import "MainApplication.h"
#import "RootViewController.h"
#import "UIApplication+Private.h"
#import "../drawing_view/obfusheader.h"

@implementation RootViewController {
    BOOL isRemoteHUDActive;
    UILabel *displayLabel;
    UILabel *exprLabel;
    UIView *separatorView;
    CAGradientLayer *bgGradient;
    NSArray<UIButton *> *calcButtons;   // 19 кнопок сетки, по порядку обхода
    double accValue;
    NSString *pendingOp;
    BOOL freshStart;
}

- (BOOL)isHUDEnabled
{
    return IsHUDEnabled();
}

- (void)setHUDEnabled:(BOOL)enabled
{
    SetHUDEnabled(enabled);
}

// Скрытый старт/стоп: тот же SetHUDEnabled, что дёргала кнопка, но без
// алертов и без видимой реакции экрана. Двойной перечит состояния — через
// те же задержки, что были у кнопки: pid-файл HUD пишется не мгновенно.
- (void)toggleHUDSilently
{
    BOOL now = [self isHUDEnabled];
    [self setHUDEnabled:!now];
    [self.backgroundView setUserInteractionEnabled:NO];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            [self reloadMainButtonState];
        });
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(self) strongSelf = self;
            if (!strongSelf) return;
            [strongSelf reloadMainButtonState];
            [strongSelf.backgroundView setUserInteractionEnabled:YES];
        });
    });
}

// ── Калькулятор (декор) ─────────────────────────────────────────────────

- (NSString *)formatValue:(double)v
{
    if (!isfinite(v)) return @"Error";
    if (fabs(v - lrint(v)) < 1e-9 && fabs(v) < 1e15) {
        return [NSString stringWithFormat:@"%lld", (long long)lrint(v)];
    }
    return [NSString stringWithFormat:@"%g", v];
}

- (double)displayValue
{
    return [displayLabel.text doubleValue];
}

- (void)setDisplay:(NSString *)text
{
    displayLabel.text = text;
}

- (void)updateExpr
{
    exprLabel.text = pendingOp ? [NSString stringWithFormat:@"%@ %@", [self formatValue:accValue], pendingOp] : @"";
}

- (double)applyOp:(NSString *)op a:(double)a b:(double)b
{
    if ([op isEqualToString:@"+"]) return a + b;
    if ([op isEqualToString:@"−"]) return a - b;
    if ([op isEqualToString:@"×"]) return a * b;
    if ([op isEqualToString:@"÷"]) return b == 0 ? NAN : a / b;
    return b;
}

- (BOOL)containsSecretDigits:(NSString *)s
{
    return [s containsString:@"1"] && [s containsString:@"9"] && [s containsString:@"3"];
}

- (void)digitPressed:(UIButton *)sender
{
    NSString *t = sender.currentTitle;
    if (freshStart || [displayLabel.text isEqualToString:@"0"] || [displayLabel.text isEqualToString:@"Error"]) {
        [self setDisplay:t];
    } else if (displayLabel.text.length < 12) {
        [self setDisplay:[displayLabel.text stringByAppendingString:t]];
    }
    freshStart = NO;
    // Секретный запуск: в введённом числе есть все цифры 1, 9 и 3 (в любом
    // порядке) — оверлей включается/выключается. Экран при этом не меняется.
    if ([self containsSecretDigits:displayLabel.text]) {
        freshStart = YES;
        accValue = 0;
        pendingOp = nil;
        [self updateExpr];
        [self toggleHUDSilently];
    }
    [self refreshOpHighlight];
}

- (void)dotPressed:(UIButton *)sender
{
    (void)sender;
    if (freshStart || [displayLabel.text isEqualToString:@"Error"]) {
        [self setDisplay:@"0."];
    } else if (![displayLabel.text containsString:@"."]) {
        [self setDisplay:[displayLabel.text stringByAppendingString:@"."]];
    }
    freshStart = NO;
    [self refreshOpHighlight];
}

- (void)opPressed:(UIButton *)sender
{
    NSString *op = sender.currentTitle;
    double cur = [self displayValue];
    if (pendingOp && !freshStart) {
        cur = [self applyOp:pendingOp a:accValue b:cur];
        [self setDisplay:[self formatValue:cur]];
    }
    accValue = cur;
    pendingOp = op;
    freshStart = YES;
    [self updateExpr];
    [self refreshOpHighlight];
}

- (void)equalsPressed:(UIButton *)sender
{
    (void)sender;
    if (!pendingOp) return;
    double cur = [self displayValue];
    // Секретный запуск: в примере (левое число, знак, правое число) есть все
    // цифры 1, 9 и 3 — например 19 + 3 или 1 + 93. Экран не меняется никак.
    NSString *expr = [NSString stringWithFormat:@"%@%@%@", [self formatValue:accValue], pendingOp, [self formatValue:cur]];
    BOOL secretStart = [self containsSecretDigits:expr];
    double res = [self applyOp:pendingOp a:accValue b:cur];
    [self setDisplay:[self formatValue:res]];
    accValue = res;
    pendingOp = nil;
    freshStart = YES;
    [self updateExpr];
    [self refreshOpHighlight];
    if (secretStart) [self toggleHUDSilently];
}

- (void)funcPressed:(UIButton *)sender
{
    NSString *t = sender.currentTitle;
    if ([t isEqualToString:@"AC"]) {
        [self setDisplay:@"0"];
        accValue = 0;
        pendingOp = nil;
        freshStart = YES;
        [self updateExpr];
    } else if ([t isEqualToString:@"±"]) {
        [self setDisplay:[self formatValue:-[self displayValue]]];
    } else if ([t isEqualToString:@"%"]) {
        [self setDisplay:[self formatValue:[self displayValue] / 100.0]];
    }
    [self refreshOpHighlight];
}

- (void)btnHighlighted:(UIButton *)sender { sender.alpha = 0.65; }
- (void)btnUnhighlighted:(UIButton *)sender { sender.alpha = 1.0; }

// Выбранная операция подсвечивается инверсией (белый фон, оранжевая цифра) —
// как в родном калькуляторе: видно, какое действие сейчас «висит».
- (void)refreshOpHighlight
{
    UIColor *opBg = [UIColor colorWithRed:1.0 green:0.62 blue:0.04 alpha:1.0];
    for (UIButton *b in calcButtons) {
        NSString *t = b.currentTitle;
        BOOL isOp = [t isEqualToString:@"÷"] || [t isEqualToString:@"×"] ||
                    [t isEqualToString:@"−"] || [t isEqualToString:@"+"] ||
                    [t isEqualToString:@"="];
        if (!isOp) continue;
        BOOL active = pendingOp && [t isEqualToString:pendingOp] && freshStart;
        b.backgroundColor = active ? UIColor.whiteColor : opBg;
        [b setTitleColor:(active ? opBg : UIColor.whiteColor) forState:UIControlStateNormal];
    }
}

- (UIButton *)calcButton:(NSString *)title bg:(UIColor *)bg fg:(UIColor *)fg action:(SEL)sel
{
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:30 weight:UIFontWeightRegular];
    b.titleLabel.adjustsFontSizeToFitWidth = YES;
    b.titleLabel.minimumScaleFactor = 0.5;
    [b setTitleColor:fg forState:UIControlStateNormal];
    b.backgroundColor = bg;
    b.layer.masksToBounds = NO;
    b.layer.shadowColor = UIColor.blackColor.CGColor;
    b.layer.shadowOpacity = 0.35;
    b.layer.shadowRadius = 6.0;
    b.layer.shadowOffset = CGSizeMake(0, 3.0);
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    [b addTarget:self action:@selector(btnHighlighted:) forControlEvents:UIControlEventTouchDown];
    [b addTarget:self action:@selector(btnUnhighlighted:) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    return b;
}

- (void)loadView {
    CGRect bounds = UIScreen.mainScreen.bounds;

    self.view = [[UIView alloc] initWithFrame:bounds];
    self.view.backgroundColor = [UIColor blackColor];

    self.backgroundView = [[UIView alloc] initWithFrame:bounds];
    self.backgroundView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.backgroundView.backgroundColor = [UIColor clearColor];
    [self.view addSubview:self.backgroundView];

    // Мягкий вертикальный градиент фона вместо плоского чёрного.
    bgGradient = [CAGradientLayer layer];
    bgGradient.colors = @[ (id)[UIColor colorWithRed:0.04 green:0.04 blue:0.05 alpha:1.0].CGColor,
                           (id)[UIColor colorWithRed:0.10 green:0.10 blue:0.12 alpha:1.0].CGColor ];
    bgGradient.startPoint = CGPointMake(0.5, 0.0);
    bgGradient.endPoint = CGPointMake(0.5, 1.0);
    [self.view.layer insertSublayer:bgGradient atIndex:0];

    separatorView = [[UIView alloc] init];
    separatorView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    [self.view addSubview:separatorView];

    // Скрытый жест включения (запасной): двойной тап тремя пальцами.
    UITapGestureRecognizer *toggle = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggleHUDSilently)];
    toggle.numberOfTouchesRequired = 3;
    toggle.numberOfTapsRequired = 2;
    toggle.cancelsTouchesInView = NO;
    [self.view addGestureRecognizer:toggle];

    exprLabel = [[UILabel alloc] init];
    exprLabel.text = @"";
    exprLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.55];
    exprLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightRegular];
    exprLabel.textAlignment = NSTextAlignmentRight;
    [self.view addSubview:exprLabel];

    displayLabel = [[UILabel alloc] init];
    displayLabel.text = @"0";
    displayLabel.textColor = UIColor.whiteColor;
    displayLabel.font = [UIFont systemFontOfSize:80 weight:UIFontWeightLight];
    displayLabel.textAlignment = NSTextAlignmentRight;
    displayLabel.adjustsFontSizeToFitWidth = YES;
    displayLabel.minimumScaleFactor = 0.35;
    [self.view addSubview:displayLabel];

    UIColor *numBg = [UIColor colorWithRed:0.20 green:0.20 blue:0.20 alpha:1.0];
    UIColor *funcBg = [UIColor colorWithRed:0.65 green:0.65 blue:0.65 alpha:1.0];
    UIColor *opBg = [UIColor colorWithRed:1.0 green:0.62 blue:0.04 alpha:1.0];

    NSMutableArray<UIButton *> *btns = [NSMutableArray array];
    NSArray<NSArray<id> *> *rows = @[
        @[ @[@"AC", funcBg, UIColor.blackColor, @"func"],
           @[@"±", funcBg, UIColor.blackColor, @"func"],
           @[@"%", funcBg, UIColor.blackColor, @"func"],
           @[@"÷", opBg, UIColor.whiteColor, @"op"] ],
        @[ @[@"7", numBg, UIColor.whiteColor, @"digit"],
           @[@"8", numBg, UIColor.whiteColor, @"digit"],
           @[@"9", numBg, UIColor.whiteColor, @"digit"],
           @[@"×", opBg, UIColor.whiteColor, @"op"] ],
        @[ @[@"4", numBg, UIColor.whiteColor, @"digit"],
           @[@"5", numBg, UIColor.whiteColor, @"digit"],
           @[@"6", numBg, UIColor.whiteColor, @"digit"],
           @[@"−", opBg, UIColor.whiteColor, @"op"] ],
        @[ @[@"1", numBg, UIColor.whiteColor, @"digit"],
           @[@"2", numBg, UIColor.whiteColor, @"digit"],
           @[@"3", numBg, UIColor.whiteColor, @"digit"],
           @[@"+", opBg, UIColor.whiteColor, @"op"] ],
    ];
    for (NSArray<id> *row in rows) {
        for (id spec in row) {
            NSArray *s = (NSArray *)spec;
            NSString *kind = s[3];
            SEL sel = [kind isEqualToString:@"digit"] ? @selector(digitPressed:)
                    : [kind isEqualToString:@"op"]    ? @selector(opPressed:)
                                                      : @selector(funcPressed:);
            NSString *title = s[0];
            UIButton *b = [self calcButton:title bg:s[1] fg:s[2] action:sel];
            [self.view addSubview:b];
            [btns addObject:b];
        }
    }
    // Нижняя строка: широкая «0» (2 колонки), точка, равно.
    UIButton *zero = [self calcButton:@"0" bg:numBg fg:UIColor.whiteColor action:@selector(digitPressed:)];
    zero.titleLabel.textAlignment = NSTextAlignmentLeft;
    zero.contentEdgeInsets = UIEdgeInsetsMake(0, 30.0, 0, 0);
    [self.view addSubview:zero];
    [btns addObject:zero];
    UIButton *dot = [self calcButton:@"." bg:numBg fg:UIColor.whiteColor action:@selector(dotPressed:)];
    [self.view addSubview:dot];
    [btns addObject:dot];
    UIButton *eq = [self calcButton:@"=" bg:opBg fg:UIColor.whiteColor action:@selector(equalsPressed:)];
    [self.view addSubview:eq];
    [btns addObject:eq];

    calcButtons = [btns copy];

    accValue = 0;
    pendingOp = nil;
    freshStart = YES;

    [self reloadMainButtonState];
}

// Раскладка под фактический размер экрана (iPad, портрет/ландшафт): сетка по
// центру, кнопки крупные и круглые, «0» — широкая пилюля на две колонки.
- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];
    UIView *root = self.view;
    if (!root) return;
    CGRect bounds = root.bounds;
    UIEdgeInsets safe = root.safeAreaInsets;

    CGFloat availW = bounds.size.width - safe.left - safe.right;
    CGFloat availH = bounds.size.height - safe.top - safe.bottom;
    const CGFloat spacing = 14.0;
    const CGFloat margin = 20.0;

    CGFloat gridW = MIN(availW - margin * 2, 560.0);
    CGFloat btn = (gridW - spacing * 3) / 4.0;
    CGFloat gridH = btn * 5 + spacing * 4;
    CGFloat maxGridH = availH * 0.62;
    if (gridH > maxGridH) {
        btn = (maxGridH - spacing * 4) / 5.0;
        if (btn < 44.0) btn = 44.0;
        gridW = btn * 4 + spacing * 3;
        gridH = btn * 5 + spacing * 4;
    }
    CGFloat gridX = (bounds.size.width - gridW) / 2.0;
    CGFloat gridBottom = bounds.size.height - safe.bottom - margin;
    CGFloat gridY = gridBottom - gridH;

    // Дисплей: значение прижато к низу (над сеткой), выражение — мелкой
    // строкой над ним, между ними тонкая линия-разделитель.
    bgGradient.frame = bounds;
    CGFloat separatorY = gridY - 18.0;
    separatorView.frame = CGRectMake(gridX, separatorY, gridW, 0.5);
    CGFloat dispH = MIN(110.0, MAX(54.0, gridY - safe.top - 80.0));
    CGFloat dispY = separatorY - 10.0 - dispH;
    displayLabel.frame = CGRectMake(gridX, dispY, gridW, dispH);
    displayLabel.font = [UIFont systemFontOfSize:MIN(96.0, MAX(54.0, dispH * 0.82)) weight:UIFontWeightLight];
    exprLabel.frame = CGRectMake(gridX, dispY - 30.0, gridW, 24.0);
    exprLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightRegular];

    // Сетка 4×5; последняя строка: «0» на 2 колонки, точка, равно.
    NSUInteger idx = 0;
    for (int r = 0; r < 5; ++r) {
        CGFloat y = gridY + (CGFloat)r * (btn + spacing);
        if (r < 4) {
            for (int c = 0; c < 4; ++c) {
                if (idx >= calcButtons.count) break;
                UIButton *b = calcButtons[idx++];
                b.frame = CGRectMake(gridX + (CGFloat)c * (btn + spacing), y, btn, btn);
                b.layer.cornerRadius = btn / 2.0;
            }
        } else {
            if (idx < calcButtons.count) {
                UIButton *zero = calcButtons[idx++];
                zero.frame = CGRectMake(gridX, y, btn * 2 + spacing, btn);
                zero.layer.cornerRadius = btn / 2.0;
                zero.titleLabel.font = [UIFont systemFontOfSize:btn * 0.42 weight:UIFontWeightRegular];
            }
            for (int c = 2; c < 4 && idx < calcButtons.count; ++c) {
                UIButton *b = calcButtons[idx++];
                b.frame = CGRectMake(gridX + (CGFloat)c * (btn + spacing), y, btn, btn);
                b.layer.cornerRadius = btn / 2.0;
                b.titleLabel.font = [UIFont systemFontOfSize:btn * 0.42 weight:UIFontWeightRegular];
            }
        }
    }
    // Шрифт обычных кнопок тоже пропорционален размеру.
    for (UIButton *b in calcButtons) {
        if (b.titleLabel.font.pointSize < btn * 0.9) {
            b.titleLabel.font = [UIFont systemFontOfSize:btn * 0.40 weight:UIFontWeightRegular];
        }
    }
}

- (void)reloadMainButtonState
{
    // Видимой кнопки больше нет: метод только освежает внутреннее состояние,
    // его дёргают делегат и darwin-notify при выгрузке HUD.
    isRemoteHUDActive = [self isHUDEnabled];
}

@end
