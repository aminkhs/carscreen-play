import XCTest
@testable import CarScreenPlay

final class CarDisplayTests: XCTestCase {
    func testRoundTripsAllFields() {
        let d = CarDisplay(
            layout: .right,
            panelPercent: 60,
            fit: .crop,
            browserBeside: true,
            buttonsHidden: true,
            safetyLock: true,
            cardFps: 4
        )
        XCTAssertEqual(d, CarDisplay.decode(d.encode()))
    }

    func testBadOrMissingValuesFallBackToDefaults() {
        XCTAssertEqual(CarDisplay(), CarDisplay.decode(nil))
        XCTAssertEqual(CarDisplay(), CarDisplay.decode("layout=SIDEWAYS;panel=999;fit=?;card=7;junk"))
    }

    func testCyclesWrapAround() {
        XCTAssertEqual(CarLayout.full, CarLayout.allCases.after(.left))
        XCTAssertEqual(CarFit.crop, CarFit.allCases.after(.fit))
        XCTAssertEqual(40, CarDisplay.panelSizes.after(70))
    }
}
