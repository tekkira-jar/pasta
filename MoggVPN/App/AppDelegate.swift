import UIKit
import SwiftUI

@objc(MVAppDelegate)
final class MVAppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.overrideUserInterfaceStyle = .dark
        window.rootViewController = UIHostingController(rootView: Home().preferredColorScheme(.dark))
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}
