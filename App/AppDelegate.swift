import UIKit
import SwiftUI

@objc(MVAppDelegate)
final class MVAppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        // Тема из настроек применяется при следующем запуске приложения.
        switch UserDefaults.standard.string(forKey: "themeChoice") ?? "dark" {
        case "light": window.overrideUserInterfaceStyle = .light
        case "system": window.overrideUserInterfaceStyle = .unspecified
        default: window.overrideUserInterfaceStyle = .dark
        }
        window.rootViewController = UIHostingController(rootView: Home())
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}
