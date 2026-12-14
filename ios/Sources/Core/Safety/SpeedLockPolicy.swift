import Foundation

/// Why video is (or is not) hidden on the car screen.
public enum LockState: Equatable, Sendable {
    case clear
    case moving
    case needPermission
    case locationOff

    public var isLocked: Bool {
        self != .clear
    }
}

/// Pure decision logic of the driving lock, kept free of UIKit/CoreLocation types so it can be unit tested.
///
/// - Video is hidden as soon as the most recent speed reading is above `limitKmh` (30 km/h).
/// - It comes back only after readings stay at or below the limit for `releaseMs` (10 seconds).
/// - The latest reading is kept even when it gets old (e.g. GPS lost in a tunnel), so losing the
///   signal while driving fast does not bring the video back.
/// - Without location permission, or with location turned off, video stays hidden (fail closed).
/// - Before the very first reading arrives (e.g. parked underground) video is allowed.
public final class SpeedLockPolicy {
    public static let limitKmh: Float = 30.0
    public static let releaseMs: Int64 = 10_000

    private var lastFastAt: Int64?

    public init() {}

    public func evaluate(
        nowMs: Int64,
        hasPermission: Bool,
        locationOn: Bool,
        latestKmh: Float?
    ) -> LockState {
        if !hasPermission { return .needPermission }
        if !locationOn { return .locationOff }
        if let kmh = latestKmh, kmh > Self.limitKmh {
            lastFastAt = nowMs
        }
        if let fastAt = lastFastAt, nowMs - fastAt < Self.releaseMs {
            return .moving
        }
        return .clear
    }

    public func reset() {
        lastFastAt = nil
    }
}
