
// ================================================================================
// Watermark:
// t.me/imguisource_bot
// t.me/ImGui_Source_FIXNEY (ImGui Source)
// t.me/il2cpp_src (shit src 🧨)
// ================================================================================

//
//  pw_icons.h — иконки меню, вшитые как PNG-экспорт из Figma.
//
//  Сгенерировано скриптом из /v1/images?format=png&scale=4 (файл
//  00PR8Psf8XRZjYlxsUpxcs). Раньше иконки собирались вручную из
//  SVG-осевых линий — и теряли вложенные ноды (у глаза не было
//  зрачка, у прицела — лишний крест через центр). Здесь лежит тот
//  самый пиксель, что отдаёт Figma: ничего не дорисовывается.
//
//  Размер в pt — размер ноды в макете (px экспорта / 4). Панель живёт
//  на kMenuScale, поэтому в tt.mm обе величины умножаются на него.
//  Цвет здесь не хранится: картинки идут шаблоном (UIImageRenderingMode
//  AlwaysTemplate), тон задаётся на месте — акцент для активного пункта,
//  #EBEBF5 60% для неактивного.
//
//  Править руками нечего — файл перезаписывается генератором.
//

#import <UIKit/UIKit.h>

// eye   3313:34 — 15.5x11.5 pt
static const char *kIconPNGEye =
    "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";
static const CGFloat kIconPNGEyeW = 15.5;
static const CGFloat kIconPNGEyeH = 11.5;

// scope 3313:37 — 15.5x15.5 pt
static const char *kIconPNGScope =
    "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";
static const CGFloat kIconPNGScopeW = 15.5;
static const CGFloat kIconPNGScopeH = 15.5;

// gear  3313:43 — 14x15.5 pt
static const char *kIconPNGGear =
    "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";
static const CGFloat kIconPNGGearW = 14;
static const CGFloat kIconPNGGearH = 15.5;

// power 3313:40 — 11x12 pt
static const char *kIconPNGPower =
    "iVBORw0KGgoAAAANSUhEUgAAACwAAAAwCAYAAABqkJjhAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAO"
    "dEVYdFNvZnR3YXJlAEZpZ21hnrGWYwAABC5JREFUeAHtmU1u20YUx/9vSAlG24VuUOUEUhctUseFuYgNoygQ3yDKCeKeQMoJqp4g9gksb1rXXZhCGru7"
    "KieoegMFKAonNPn6hrJlfVAzY2skJ0B+gCWZfNT8OZx5XyJ4hH/YqOEdt8Go5wcIRyhxk345+weeIHiCd6IqLpO/QFyZOtVHCZEv0Qq+SJOXBWI1VST8"
    "IzzhTzA4mnuK8ASe8CKYdx5WsSI8zvBq+CR42Xx0gkPTSd7+ZhcUPkHGVSh1hIAPfQaBfAztv/n9noxRyw8E4QEdv9qfZz83cPDWo315fTp1uDAI5F4i"
    "VX9j7ijcp5PzBzNj6Mh4wfGM/yY6oJPXjaKvUsVi19sFYjU6CBzAFxd8VBhsmJ/y1ka76JIZwby90ZS355gLbfrwu/z4YSRiv5xvkT3nx4/2po9OCB6u"
    "p6yFDwXin+Rp18cPTc7wZRLDzoCO/+xjUb5Y64FpYDfkiaUxEix30jA/oisIP8MD1IkHCPDCwVKW4HeN6/9uZpipZb+YZfeeOdi5Qb+9bssk2Tdxmjav"
    "P+aCnWaX0KffzxvwjLi7hry+sZhVeWcj0h+GM0y0CxshIiyLoGQfP01b+k3xblQRv2fJV2UpeI5w49Bx3Jcn2LJYbXIUVRT+exfBRomaWDafle2buZxG"
    "SjZbZLbi7jJn95rcawBdoxFfimBQzWikVAerQvGh8TxxVWYYD8xG1MOqyMg8wzK5yurOLkK74LU1h4jlwOflvvE8U8WawFMcW8VY1x9b1ubk95io+Ks4"
    "StgrzA1I59D+vIyyJSCuqaR4kh7C0lcYzTQNZz107/rkMcHMQJdIb+XPYBhWoSsNB/IAgAUi4r8XdZDhocvTUjLH5k3FXMeqCCwulvmtLAnuG42yzB7n"
    "fZEp81hEsUKQWQKDxPCprH8Z5NWOqT+nUUoEr7lk/rSHZZMlLYuFVDp/xCr3fbrxbESq2Kt8dBkMa8nCKn3cKtc43JJBug8bafZSp3fwzFUjPLYaBsG+"
    "fhs1UmSd6os2LZe9QVKOXKKfC/kElLRYNnsHXe2cnOU5z43TC5zK+xpK72P+ft1erFpwFqtRwahYHQmW0j0GnGJ+DQniRda0RM8IYdJzEqurnbFe22RY"
    "CcoNt16BtKzS7FT333jra2eXp4XKNafShzt1bCnM5CEzzUDe/nZXRB/idvTk1rtyEx1QOkAS3Nx0mSTcSlWT6Shm8bPTBMGz6U5mYfeSt9ebkhK2cJ8Q"
    "XhT1QOa3W+9T9Byxw1MG7kW0QezwtIV8TWeq7bRJFkI2e6ie0a+vjLmNvUQ6Oe9IYh459cDuTld+k67bxOZ6cAty/5mqFuwR0ZUuAtXSSY3rBXf6cTwX"
    "nlFDlkp0+6Uij15lB6Cgcxuho6uxILl4DuqSbcm7lFosQWViBBFIWU9Kn57ucdxF5Dj/A9e5nUmQmKS1AAAAAElFTkSuQmCC";
static const CGFloat kIconPNGPowerW = 11;
static const CGFloat kIconPNGPowerH = 12;

// check 3313:46 — 8.75x7 pt
static const char *kIconPNGCheck =
    "iVBORw0KGgoAAAANSUhEUgAAACMAAAAcCAYAAADr9QYhAAAACXBIWXMAAAsTAAALEwEAmpwYAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAO"
    "dEVYdFNvZnR3YXJlAEZpZ21hnrGWYwAAAOBJREFUeAHd1e8NgjAQBfCLE7iBjuBIbKIjuIFuoBvICG7gCIzwvAb0g6H0KveOhJdcSAgtP+g/keAAaLQe"
    "6PPSOmttJTr60iPG85TITEA+aSQiBkjKZSPkJIheTrJ0jH+EP0yVEN4EroWAtbTXBdGbe/S7YjfUTWsnFfGEdCMN0r1DGGTo6D7RsAiC5xwxdJAFwXuy"
    "YnyIiiAwVo0+1Bo7/ILAWr7IT+Ac6Ap76veR9MWwg3gQEmj+zuoE8tviZ4L8z5o/QdRDrwbEg1SC+BAjKA5SAMVDMqDlID+glgV5Ayzp+/1YxlBVAAAA"
    "AElFTkSuQmCC";
static const CGFloat kIconPNGCheckW = 8.75;
static const CGFloat kIconPNGCheckH = 7;

