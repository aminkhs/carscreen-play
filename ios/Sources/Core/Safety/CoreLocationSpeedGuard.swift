import CoreLocation
import Foundation

@MainActor
public final class CoreLocationSpeedGuard: NSObject, ObservableObject, CLLocationManagerDelegate {
    public static let shared = CoreLocationSpeedGuard()

    @Published public private(set) var state: LockState = .clear
    @Published public private(set) var speedKmh: Float?
    @Published public private(set) var authorizationStatus: CLAuthorizationStatus
    @Published public private(set) var locationServicesEnabled: Bool
    @Published public private(set) var running: Bool = false

    private let manager = CLLocationManager()
    private let policy = SpeedLockPolicy()
    private var timer: Timer?
    private var lastLocation: CLLocation?
    private var lastReadingAtMs: Int64?

    public override init() {
        self.authorizationStatus = manager.authorizationStatus
        self.locationServicesEnabled = true
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = kCLDistanceFilterNone
        manager.activityType = .automotiveNavigation
        refreshLocationServicesEnabled()
    }

    public var hasLocationPermission: Bool {
        authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
    }

    public var readingAgeMs: Int64? {
        guard let lastReadingAtMs else { return nil }
        return Self.nowMs() - lastReadingAtMs
    }

    /// Side card next to Apple Maps / Waze fails closed unless a fresh (<= 15s) reading is <= 30 km/h.
    public var isSideCardAllowed: Bool {
        guard state == .clear else { return false }
        guard let age = readingAgeMs, age <= 15_000 else { return false }
        return true
    }

    public func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    public func start() {
        guard !running else { return }
        running = true
        refreshAvailability()
        if hasLocationPermission {
            manager.startUpdatingLocation()
        }
        evaluate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.evaluate()
            }
        }
    }

    public func stop() {
        running = false
        timer?.invalidate()
        timer = nil
        manager.stopUpdatingLocation()
        lastLocation = nil
        speedKmh = nil
        lastReadingAtMs = nil
        policy.reset()
        state = .clear
    }

    public func refreshAvailability() {
        authorizationStatus = manager.authorizationStatus
        refreshLocationServicesEnabled()
        evaluate()
    }

    private func refreshLocationServicesEnabled() {
        Task.detached(priority: .utility) { [weak self] in
            let enabled = CLLocationManager.locationServicesEnabled()
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.locationServicesEnabled = enabled
                self.evaluate()
            }
        }
    }

    private func evaluate() {
        guard running else { return }
        state = policy.evaluate(
            nowMs: Self.nowMs(),
            hasPermission: hasLocationPermission,
            locationOn: locationServicesEnabled,
            latestKmh: speedKmh
        )
    }

    private static func nowMs() -> Int64 {
        Int64(ProcessInfo.processInfo.systemUptime * 1000.0)
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorizationStatus = status
            self.refreshLocationServicesEnabled()
            if self.running && self.hasLocationPermission {
                self.manager.startUpdatingLocation()
            }
            self.evaluate()
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        Task { @MainActor in
            let kmh: Float?
            if latest.speed >= 0 {
                kmh = Float(latest.speed * 3.6)
            } else if let prev = self.lastLocation {
                let dt = latest.timestamp.timeIntervalSince(prev.timestamp)
                if dt > 0.5 {
                    kmh = Float((latest.distance(from: prev) / dt) * 3.6)
                } else {
                    kmh = nil
                }
            } else {
                kmh = nil
            }
            self.lastLocation = latest
            if let kmh {
                self.speedKmh = kmh
                self.lastReadingAtMs = Self.nowMs()
            }
            self.evaluate()
        }
    }
}
