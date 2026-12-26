import SwiftUI

@main struct Launcher {
    static func main() {
        let m = String(bytes: [45,45,116,117,110,110,101,108], encoding: .utf8) ?? ""
    if CommandLine.arguments.contains(m) {
            MoggHudRun()
            exit(0)
        }
        MoggVPNApp.main()
    }
}
