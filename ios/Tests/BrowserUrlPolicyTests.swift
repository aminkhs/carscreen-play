import XCTest
@testable import CarScreenPlay

final class BrowserUrlPolicyTests: XCTestCase {
    func testNormalizesWebsiteAndSearch() throws {
        XCTAssertEqual("https://youtube.com", try BrowserUrlPolicy.normalize(" youtube.com "))
        XCTAssertTrue(try BrowserUrlPolicy.normalize("Persian music").hasPrefix("https://www.google.com/search?q="))
    }

    func testBlocksScriptFileDataAndEmbeddedCredentials() {
        let blocked = [
            "javascript:alert(1)",
            "file:///sdcard/x",
            "content://x/a",
            "data:text/html,test",
            "https://user:password@example.org/",
            "intent://youtube.com"
        ]
        for candidate in blocked {
            XCTAssertFalse(BrowserUrlPolicy.isWebUrl(candidate), "Expected blocked: \(candidate)")
        }
    }

    func testAccountRoutingUsesExactHost() {
        XCTAssertTrue(BrowserUrlPolicy.requiresAccountBrowser("https://accounts.google.com/signin"))
        XCTAssertFalse(BrowserUrlPolicy.requiresAccountBrowser("https://accounts.google.com.evil.example/signin"))
        XCTAssertFalse(BrowserUrlPolicy.requiresAccountBrowser("https://example.org/?next=accounts.google.com"))
    }

    func testRejectsScriptFromAddressBar() {
        XCTAssertThrowsError(try BrowserUrlPolicy.normalize("javascript:alert(1)")) { err in
            XCTAssertEqual(err as? BrowserUrlPolicyError, .unsupportedScheme)
        }
    }
}
