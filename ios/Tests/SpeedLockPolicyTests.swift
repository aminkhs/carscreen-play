import XCTest
@testable import CarScreenPlay

final class SpeedLockPolicyTests: XCTestCase {
    private var policy: SpeedLockPolicy!

    override func setUp() {
        super.setUp()
        policy = SpeedLockPolicy()
    }

    private func at(
        _ ms: Int64,
        _ kmh: Float?,
        permission: Bool = true,
        locationOn: Bool = true
    ) -> LockState {
        policy.evaluate(nowMs: ms, hasPermission: permission, locationOn: locationOn, latestKmh: kmh)
    }

    func testAllowsVideoBeforeFirstReadingAndAtOrBelowLimit() {
        XCTAssertEqual(LockState.clear, at(0, nil))
        XCTAssertEqual(LockState.clear, at(1_000, 0))
        XCTAssertEqual(LockState.clear, at(2_000, 30)) // exactly 30 km/h is allowed
    }

    func testHidesVideoAboveLimit() {
        XCTAssertEqual(LockState.moving, at(0, 30.5))
    }

    func testVideoReturnsOnlyAfterTenSecondsAtOrBelowLimit() {
        _ = at(0, 50)
        XCTAssertEqual(LockState.moving, at(1_000, 10))
        XCTAssertEqual(LockState.moving, at(9_999, 10))
        XCTAssertEqual(LockState.clear, at(10_000, 10))
    }

    func testAnotherFastReadingRestartsTheTimer() {
        _ = at(0, 50)
        _ = at(8_000, 31)
        XCTAssertEqual(LockState.moving, at(17_000, 0))
        XCTAssertEqual(LockState.clear, at(18_000, 0))
    }

    func testStaleFastReadingKeepsVideoHidden() {
        // GPS lost in a tunnel: the last reading (80 km/h) stays the latest reading.
        _ = at(0, 80)
        XCTAssertEqual(LockState.moving, at(60_000, 80))
    }

    func testFailsClosedWithoutPermissionOrLocation() {
        XCTAssertEqual(LockState.needPermission, at(0, 0, permission: false))
        XCTAssertEqual(LockState.locationOff, at(0, 0, locationOn: false))
    }

    func testResetClearsState() {
        _ = at(0, 90)
        policy.reset()
        XCTAssertEqual(LockState.clear, at(1_000, 0))
    }
}
