import Foundation
import SwiftUI

public enum ThemeMode: String, CaseIterable, Codable, Sendable {
    case light = "Light"
    case dark = "Dark"
    case system = "System"
}

public enum QualityCeiling: String, CaseIterable, Codable, Sendable {
    case auto = "Auto"
    case p1080 = "1080p"
    case p720 = "720p"
    case p480 = "480p"

    public var maxBitrate: Double {
        switch self {
        case .auto: return 0
        case .p1080: return 8_000_000
        case .p720: return 4_000_000
        case .p480: return 1_800_000
        }
    }
}

public struct AppSettings: Equatable, Codable, Sendable {
    public var theme: ThemeMode
    public var qualityCeiling: QualityCeiling
    public var subtitleLanguage: String
    public var subtitleEncoding: String
    public var subtitleFontSize: Double
    public var vehicleModel: String
    public var testStreamURL: String

    public init(
        theme: ThemeMode = .light,
        qualityCeiling: QualityCeiling = .auto,
        subtitleLanguage: String = "fa",
        subtitleEncoding: String = "UTF-8",
        subtitleFontSize: Double = 18,
        vehicleModel: String = "CarPlay Head Unit",
        testStreamURL: String = "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8"
    ) {
        self.theme = theme
        self.qualityCeiling = qualityCeiling
        self.subtitleLanguage = subtitleLanguage
        self.subtitleEncoding = subtitleEncoding
        self.subtitleFontSize = subtitleFontSize
        self.vehicleModel = vehicleModel
        self.testStreamURL = testStreamURL
    }
}

@MainActor
public final class AppSettingsStore: ObservableObject {
    public static let shared = AppSettingsStore()
    private static let key = "app_settings_v1"

    @Published public var settings: AppSettings {
        didSet { persist() }
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            self.settings = decoded
        } else {
            self.settings = AppSettings()
        }
    }

    public func reset() {
        settings = AppSettings()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
