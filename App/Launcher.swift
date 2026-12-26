import UIKit

@main struct Launcher {
    static func main() {
        // Отдельного HUD-процесса нет: ESP живёт в этом же приложении
        // и поднимается окном по кнопке теста пинга (ESPLauncher).
        _ = UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(MVAppDelegate.self))
    }
}
