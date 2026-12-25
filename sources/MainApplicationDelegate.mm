
// ================================================================================
// TG: @imguisource_bot | @ImGui_Source_FIXNEY | @il2cpp_src
// ================================================================================

//
//  MainApplicationDelegate.mm
//  TrollSpeed
//
//  Created by Lessica on 2024/1/24.
//

#import <notify.h>
#import <signal.h>

#import "MainApplicationDelegate.h"
#import "MainApplication.h"
#import "RootViewController.h"

#import "HUDHelper.h"

@implementation MainApplicationDelegate {
    RootViewController *_rootViewController;
}

- (instancetype)init {
    self = [super init];
    return self;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary <UIApplicationLaunchOptionsKey, id> *)launchOptions {
    _rootViewController = [[RootViewController alloc] init];

    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    [self.window setRootViewController:_rootViewController];
    [self.window makeKeyAndVisible];

    // HUD поднимается отсюда через posix_spawn, значит лоадер — его родитель.
    // Убитый HUD остаётся зомби, пока родитель не сделает wait: процесс уже мёртв,
    // но запись в таблице живёт, и kill(pid, 0) по ней возвращает 0. SIG_IGN на
    // SIGCHLD — штатный способ отдать реап ядру; иначе каждый цикл Unload -> Run
    // оставляет в лоадере ещё одного неубранного ребёнка.
    //
    // Других детей у лоадера нет: posix_spawn — единственный вызов, порождающий
    // процесс (ни system(), ни NSTask в проекте не используются), так что
    // глобальный SIG_IGN здесь ничего не задевает.
    signal(SIGCHLD, SIG_IGN);

    // HUD — отдельный процесс, и умереть он может не только от кнопки лоадера,
    // но и изнутри самого оверлея (Misc -> Unload, тот же SetHUDEnabled(NO)).
    // В этом случае лоадер о выгрузке не узнаёт: applicationDidBecomeActive: у
    // него не срабатывает, а своих таймеров на перечитку pid-файла нет — кнопка
    // так и висит на "Unload", хотя HUD уже мёртв. Слушаем тот же darwin-notify,
    // который постит SetHUDEnabled(), и обновляем состояние кнопки.
    __weak MainApplicationDelegate *weakDelegate = self;
    static int hudDestroyToken = 0;
    notify_register_dispatch(NOTIFY_DESTROY_HUD, &hudDestroyToken, dispatch_get_main_queue(), ^(int token) {
        (void)token;
        __strong MainApplicationDelegate *strongDelegate = weakDelegate;
        if (!strongDelegate) return;
        [strongDelegate->_rootViewController reloadMainButtonState];
    });

    return YES;
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
    __weak MainApplicationDelegate *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^(void) {
        __strong MainApplicationDelegate *strongSelf = weakSelf;
        [strongSelf->_rootViewController reloadMainButtonState];
    });
}

@end
