#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// In-process запуск ESP: отделено процесса нет. Кнопка теста пинга в UI
/// вызывает +launchOnPingTest — оверлей поднимается окном в этом же
/// приложении (passthrough везде, кроме меню ESP). Unload в меню ESP
/// вызывает +stopESP и останавливает рендер-цикл.
@interface ESPLauncher : NSObject

+ (void)launchOnPingTest;
+ (void)stopESP;
+ (BOOL)isActive;

@end

NS_ASSUME_NONNULL_END
