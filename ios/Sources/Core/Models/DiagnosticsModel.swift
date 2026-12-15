import AVFoundation
import CarPlay
import CoreLocation
import Foundation
import UIKit

public struct DeviceFacts: Codable, Sendable {
    public let appName: String
    public let version: String
    public let bundleId: String
    public let drivingLockMode: String
    public let iosVersion: String
    public let deviceModel: String
    public let carPlayConnected: Bool
    public let externalScreenCount: Int
    public let locationAuth: String
    public let audioRoute: String
    public let capturedAt: Date
}

public struct CapabilityItem: Identifiable, Codable, Sendable {
    public let id: String
    public let title: String
    public let status: CapabilityStatus
    public let detail: String

    public init(id: String, title: String, status: CapabilityStatus, detail: String) {
        self.id = id
        self.title = title
        self.status = status
        self.detail = detail
    }
}

public enum CapabilityStatus: String, Codable, Sendable {
    case ready = "READY"
    case conditional = "CONDITIONAL"
    case info = "INFO"
}

public struct TestObservation: Identifiable, Codable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let note: String
    public let passed: Bool

    public init(id: UUID = UUID(), timestamp: Date = Date(), note: String, passed: Bool) {
        self.id = id
        self.timestamp = timestamp
        self.note = note
        self.passed = passed
    }
}

@MainActor
public final class DiagnosticsStore: ObservableObject {
    public static let shared = DiagnosticsStore()
    private static let journalKey = "diagnostics_journal_v1"

    @Published public private(set) var facts: DeviceFacts
    @Published public private(set) var capabilities: [CapabilityItem] = []
    @Published public private(set) var observations: [TestObservation] = []

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.journalKey),
           let decoded = try? JSONDecoder().decode([TestObservation].self, from: data) {
            self.observations = decoded
        }
        self.facts = Self.collectFacts()
        self.capabilities = Self.buildCapabilities(facts: self.facts)
    }

    public func refresh() {
        facts = Self.collectFacts()
        capabilities = Self.buildCapabilities(facts: facts)
    }

    public func addObservation(note: String, passed: Bool) {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        observations.insert(TestObservation(note: trimmed, passed: passed), at: 0)
        persistObservations()
    }

    public func clearObservations() {
        observations.removeAll()
        persistObservations()
    }

    public func exportJSON() -> String {
        struct Payload: Codable {
            let facts: DeviceFacts
            let capabilities: [CapabilityItem]
            let observations: [TestObservation]
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let payload = Payload(facts: facts, capabilities: capabilities, observations: observations)
        guard let data = try? encoder.encode(payload),
              let string = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return string
    }

    public func exportText() -> String {
        var lines: [String] = [
            "CarScreen Play Diagnostics Report",
            "App: \(facts.appName) v\(facts.version) (\(facts.bundleId))",
            "Build Mode: \(facts.drivingLockMode)",
            "Device: \(facts.deviceModel) — iOS \(facts.iosVersion)",
            "CarPlay Connected: \(facts.carPlayConnected ? "Yes" : "No")",
            "External Screens: \(facts.externalScreenCount)",
            "Location Auth: \(facts.locationAuth)",
            "Audio Route: \(facts.audioRoute)",
            "",
            "Capabilities:"
        ]
        for cap in capabilities {
            lines.append("- [\(cap.status.rawValue)] \(cap.title): \(cap.detail)")
        }
        lines.append("")
        lines.append("Manual Test Journal (\(observations.count)):")
        for obs in observations {
            lines.append("- [\(obs.passed ? "PASS" : "FAIL")] \(obs.note)")
        }
        return lines.joined(separator: "\n")
    }

    private func persistObservations() {
        if let data = try? JSONEncoder().encode(observations) {
            defaults.set(data, forKey: Self.journalKey)
        }
    }

    private static func collectFacts() -> DeviceFacts {
        let auth = CLLocationManager().authorizationStatus
        let authLabel: String = switch auth {
        case .authorizedAlways: "Always"
        case .authorizedWhenInUse: "When In Use"
        case .denied: "Denied"
        case .restricted: "Restricted"
        case .notDetermined: "Not Determined"
        @unknown default: "Unknown"
        }

        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        let route = outputs.isEmpty
            ? "Default Speaker"
            : outputs.map { "\($0.portName) (\($0.portType.rawValue))" }.joined(separator: ", ")

        let externalCount = ExternalDisplayMonitor.shared.externalDisplayCount

        return DeviceFacts(
            appName: BuildConfig.appDisplayName,
            version: BuildConfig.appVersion,
            bundleId: Bundle.main.bundleIdentifier ?? "com.cartvlab.ios",
            drivingLockMode: BuildConfig.drivingLockEnforced ? "Public (DRIVING_LOCK enforced at 30 km/h)" : "Personal (Optional lock)",
            iosVersion: UIDevice.current.systemVersion,
            deviceModel: UIDevice.current.model,
            carPlayConnected: CarPlayConnectionState.shared.isConnected,
            externalScreenCount: externalCount,
            locationAuth: authLabel,
            audioRoute: route,
            capturedAt: Date()
        )
    }

    private static func buildCapabilities(facts: DeviceFacts) -> [CapabilityItem] {
        [
            CapabilityItem(
                id: "carplay_scene",
                title: "Apple CarPlay Scene",
                status: facts.carPlayConnected ? .ready : .conditional,
                detail: facts.carPlayConnected
                    ? "CPTemplateApplicationScene active (videoPlaybackSupported: \(CarPlayConnectionState.shared.supportsVideoPlayback ? "Yes" : "No"))."
                    : "Configured in Info.plist with iOS 26.4+ CPPlaybackConfiguration.video; test via Simulator External Displays → CarPlay."
            ),
            CapabilityItem(
                id: "live_cover",
                title: "CarPlay Live Side Card",
                status: .ready,
                detail: "AVPlayerItemVideoOutput + MPNowPlayingInfoCenter updates artwork at 1–4 fps."
            ),
            CapabilityItem(
                id: "airplay_pip",
                title: "AirPlay Video & PiP",
                status: .ready,
                detail: "AVRoutePickerView, .longFormVideo policy & AVPlayer external playback active: \(SharedPlayer.shared.isExternalPlaybackActive ? "Yes" : "Standby")."
            ),
            CapabilityItem(
                id: "speed_lock",
                title: "GPS Driving Lock (30 km/h)",
                status: facts.locationAuth == "When In Use" || facts.locationAuth == "Always" ? .ready : .conditional,
                detail: "Current authorization: \(facts.locationAuth). Fail-closed above 30 km/h on car card."
            ),
            CapabilityItem(
                id: "entitlements",
                title: "CarPlay Entitlements",
                status: .info,
                detail: "Free Personal Teams run on iPhone + Simulator; real car CarPlay requires Apple-approved com.apple.developer.carplay-video (or carplay-audio) in a paid profile."
            )
        ]
    }
}
