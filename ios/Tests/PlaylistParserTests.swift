import XCTest
@testable import CarScreenPlay

final class PlaylistParserTests: XCTestCase {
    func testParsesBomTitlesAndIgnoresUnsupportedSchemes() throws {
        let input = "\u{FEFF}#EXTM3U\n#EXTINF:-1,نمونه\nhttps://example.org/video.mp4\nfile:///private/video.mp4\njavascript:alert(1)\ncontent://test/2"
        let parsed = try PlaylistParser.parse(input)
        XCTAssertEqual(2, parsed.count)
        XCTAssertEqual("نمونه", parsed[0].title)
        XCTAssertEqual("content://test/2", parsed[1].uri)
    }

    func testResolvesRemoteRelativeEntriesOnlyWithBase() throws {
        XCTAssertTrue(try PlaylistParser.parse("video.mp4").isEmpty)
        let resolved = try PlaylistParser.parse("video.mp4", baseUrl: "https://example.org/media/list.m3u")
        XCTAssertEqual(1, resolved.count)
        XCTAssertEqual("https://example.org/media/video.mp4", resolved[0].uri)
    }

    func testRefusesHlsAsPlaylist() {
        XCTAssertThrowsError(try PlaylistParser.parse("#EXTM3U\n#EXT-X-TARGETDURATION:6\nsegment.ts")) { err in
            XCTAssertEqual(err as? PlaylistParserError, .hlsPlaylistUnsupported)
        }
    }

    func testIgnoresEmptyAndComments() throws {
        XCTAssertTrue(try PlaylistParser.parse("\n# test\n").isEmpty)
    }

    func testEnforcesEntryLimit() {
        let lines = (1...1001).map { "https://example.org/\($0).mp4" }.joined(separator: "\n")
        XCTAssertThrowsError(try PlaylistParser.parse(lines)) { err in
            XCTAssertEqual(err as? PlaylistParserError, .exceedsEntryLimit)
        }
    }
}
