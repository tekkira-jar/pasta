import UIKit
import SwiftUI

@objc(MVAppDelegate)
final class MVAppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.backgroundColor = UIColor(red: 0.027, green: 0.043, blue: 0.086, alpha: 1)
        // Тема из настроек применяется при следующем запуске приложения.
        switch UserDefaults.standard.string(forKey: "themeChoice") ?? "dark" {
        case "light": window.overrideUserInterfaceStyle = .light
        case "system": window.overrideUserInterfaceStyle = .unspecified
        default: window.overrideUserInterfaceStyle = .dark
        }
        let hosting = UIHostingController(rootView: Home())
        hosting.view.backgroundColor = UIColor(red: 0.027, green: 0.043, blue: 0.086, alpha: 1)
        window.rootViewController = hosting
        window.makeKeyAndVisible()
        self.window = window
        // Оверлей стартует сам при запуске приложения — включать вручную не надо.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            MoggSvcStart()
        }
        return true
    }
}
