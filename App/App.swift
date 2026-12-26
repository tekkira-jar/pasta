import SwiftUI

@main struct MoggVPNApp: App {
    @AppStorage("themeChoice") private var themeChoice = "dark"

    private var scheme: ColorScheme? {
        switch themeChoice {
        case "dark": return .dark
        case "light": return .light
        default: return nil
        }
    }

    var body: some Scene {
        WindowGroup {
            Home().preferredColorScheme(scheme)
        }
    }
}
