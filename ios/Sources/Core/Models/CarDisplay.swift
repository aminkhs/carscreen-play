import AVFoundation
import Foundation

public enum CarLayout: String, CaseIterable, Codable, Sendable {
    case full = "FULL"
    case right = "RIGHT"
    case left = "LEFT"

    public var label: String {
        switch self {
        case .full: return "Full screen"
        case .right: return "Right side"
        case .left: return "Left side"
        }
    }
}

public enum CarFit: String, CaseIterable, Codable, Sendable {
    case fit = "FIT"
    case crop = "CROP"
    case stretch = "STRETCH"

    public var label: String {
        switch self {
        case .fit: return "Full size"
        case .crop: return "Cropped"
        case .stretch: return "Stretched"
        }
    }

    public var hint: String {
        switch self {
        case .fit: return "Whole picture, black bars if needed"
        case .crop: return "Fills the area, edges cut off"
        case .stretch: return "Fills the area, picture distorted"
        }
    }

    public var videoGravity: AVLayerVideoGravity {
        switch self {
        case .fit: return .resizeAspect
        case .crop: return .resizeAspectFill
        case .stretch: return .resize
        }
    }
}

public struct CarDisplay: Equatable, Codable, Sendable {
    public var layout: CarLayout
    public var panelPercent: Int
    public var fit: CarFit
    public var browserBeside: Bool
    public var buttonsHidden: Bool
    public var safetyLock: Bool
    public var cardFps: Int

    public init(
        layout: CarLayout = .full,
        panelPercent: Int = 50,
        fit: CarFit = .fit,
        browserBeside: Bool = false,
        buttonsHidden: Bool = false,
        safetyLock: Bool = false,
        cardFps: Int = 2
    ) {
        self.layout = layout
        self.panelPercent = panelPercent
        self.fit = fit
        self.browserBeside = browserBeside
        self.buttonsHidden = buttonsHidden
        self.safetyLock = safetyLock
        self.cardFps = cardFps
    }

    public static let panelSizes: [Int] = [40, 50, 60, 70]
    public static let cardRates: [Int] = [0, 1, 2, 4]

    public static func cardLabel(_ fps: Int) -> String {
        fps == 0 ? "Still" : "\(fps) fps"
    }

    public func encode() -> String {
        "layout=\(layout.rawValue);panel=\(panelPercent);fit=\(fit.rawValue);browser=\(browserBeside ? 1 : 0);hidden=\(buttonsHidden ? 1 : 0);lock=\(safetyLock ? 1 : 0);card=\(cardFps)"
    }

    public static func decode(_ value: String?) -> CarDisplay {
        guard let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return CarDisplay()
        }
        var map: [String: String] = [:]
        for part in value.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            if kv.count == 2 {
                map[String(kv[0])] = String(kv[1])
            }
        }
        let layout = map["layout"].flatMap(CarLayout.init(rawValue:)) ?? .full
        let panel = map["panel"].flatMap(Int.init).flatMap { (20...80).contains($0) ? $0 : nil } ?? 50
        let fit = map["fit"].flatMap(CarFit.init(rawValue:)) ?? .fit
        let browser = map["browser"] == "1"
        let hidden = map["hidden"] == "1"
        let lock = map["lock"] == "1"
        let card = map["card"].flatMap(Int.init).flatMap { cardRates.contains($0) ? $0 : nil } ?? 2
        return CarDisplay(
            layout: layout,
            panelPercent: panel,
            fit: fit,
            browserBeside: browser,
            buttonsHidden: hidden,
            safetyLock: lock,
            cardFps: card
        )
    }
}

public extension Array where Element: Equatable {
    func after(_ item: Element) -> Element {
        guard !isEmpty else { return item }
        guard let idx = firstIndex(of: item) else { return self[0] }
        return self[(idx + 1) % count]
    }
}

@MainActor
public final class SharedCarDisplayStore: ObservableObject {
    public static let shared = SharedCarDisplayStore()
    private static let storageKey = "car_display"

    @Published public private(set) var display: CarDisplay

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.display = CarDisplay.decode(defaults.string(forKey: Self.storageKey))
    }

    public func update(_ change: (inout CarDisplay) -> Void) {
        var next = display
        change(&next)
        guard next != display else { return }
        display = next
        defaults.set(next.encode(), forKey: Self.storageKey)
    }

    public func reset() {
        display = CarDisplay()
        defaults.removeObject(forKey: Self.storageKey)
    }
}
