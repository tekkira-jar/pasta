import UIKit

@main struct Launcher {
    static func main() {
        if MoggHudMode() {
            MoggHudRun()
            exit(0)
        }
        _ = UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(MVAppDelegate.self))
    }
}
