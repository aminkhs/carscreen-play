import SwiftUI
import UIKit

@MainActor
public final class PhoneSceneDelegate: UIResponder, UIWindowSceneDelegate {
    public var window: UIWindow?

    public func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        if windowScene.session.role == .windowExternalDisplayNonInteractive {
            let externalWindow = UIWindow(windowScene: windowScene)
            externalWindow.rootViewController = UIHostingController(rootView: CarVideoSurfaceView())
            externalWindow.isHidden = false
            self.window = externalWindow
            return
        }

        let initialRoute = Self.initialRouteFromLaunchArgs()
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = UIHostingController(rootView: RootAppView(initialRoute: initialRoute))
        window.makeKeyAndVisible()
        self.window = window
    }

    private static func initialRouteFromLaunchArgs() -> AppRoute {
        let args = ProcessInfo.processInfo.arguments
        if let idx = args.firstIndex(of: "-initialScreen"), idx + 1 < args.count {
            switch args[idx + 1].lowercased() {
            case "carsetup", "carplay": return .carSetup
            case "playback", "videos": return .videos
            case "browser", "youtube": return .browser
            case "airplay": return .airPlay
            case "diagnostics": return .diagnostics
            case "testdisplay": return .testDisplay
            case "settings": return .settings
            default: return .home
            }
        }
        return .home
    }
}
