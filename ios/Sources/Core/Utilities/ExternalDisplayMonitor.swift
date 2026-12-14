import CarPlay
import Combine
import UIKit

@MainActor
public final class ExternalDisplayMonitor: ObservableObject {
    public static let shared = ExternalDisplayMonitor()

    @Published public private(set) var connectedScreenCount: Int = 1
    @Published public private(set) var externalDisplayCount: Int = 0
    @Published public private(set) var primaryMaxFramesPerSecond: Int = 60

    private var observers: [NSObjectProtocol] = []

    private init() {
        refresh()
        let center = NotificationCenter.default
        let names: [Notification.Name] = [
            UIScene.willConnectNotification,
            UIScene.didDisconnectNotification,
            UIScene.didActivateNotification
        ]
        observers = names.map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refresh()
                }
            }
        }
    }

    public var hasExternalDisplay: Bool {
        externalDisplayCount > 0 || connectedScreenCount > 1
    }

    public func refresh() {
        let sessions = UIApplication.shared.openSessions
        let connectedScenes = UIApplication.shared.connectedScenes

        let windowScenes = connectedScenes.compactMap { $0 as? UIWindowScene }
        let uniqueScreens = Set(windowScenes.map { ObjectIdentifier($0.screen) })
        connectedScreenCount = max(1, uniqueScreens.count)

        let externalScenesCount = sessions.filter { session in
            session.role == .windowExternalDisplayNonInteractive
                || session.scene is CPTemplateApplicationScene
        }.count
        externalDisplayCount = max(externalScenesCount, max(0, connectedScreenCount - 1))

        if let activeWindowScene = windowScenes.first(where: { $0.session.role == .windowApplication }) ?? windowScenes.first {
            primaryMaxFramesPerSecond = max(60, activeWindowScene.screen.maximumFramesPerSecond)
        }
    }
}
