import UIKit

@main struct Launcher {
    static func main() {
        if MoggSvcMode() {
            MoggSvcRun()
            exit(0)
        }
        _ = UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(MVAppDelegate.self))
    }
}
