import SwiftUI

@main struct Launcher {
    static func main() {
        if MoggHudMode() {
            MoggHudRun()
            exit(0)
        }
        MoggVPNApp.main()
    }
}
