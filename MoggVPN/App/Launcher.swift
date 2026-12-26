import SwiftUI

@main struct Launcher {
    static func main() {
        if CommandLine.arguments.contains("--tunnel") {
            MoggHudRun()
            exit(0)
        }
        MoggVPNApp.main()
    }
}
