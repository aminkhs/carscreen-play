import XCTest
@testable import CarScreenPlay

final class SubtitleParserTests: XCTestCase {
    func testParsesUtf8PersianSrtAndMatchesActiveCue() throws {
        let srt = """
        \u{FEFF}1
        00:00:00,000 --> 00:00:03,000
        سلام! این یک زیرنویس آزمایشی فارسی است.

        2
        00:00:03,500 --> 00:00:06,000
        <i>آزمایش پخش ویدیو</i>
        """
        let data = Data(srt.utf8)
        let cues = try SubtitleParser.parse(data: data, filename: "test-subtitles-fa.srt", encodingName: "UTF-8")
        XCTAssertEqual(2, cues.count)
        XCTAssertEqual("سلام! این یک زیرنویس آزمایشی فارسی است.", cues[0].text)
        XCTAssertEqual("آزمایش پخش ویدیو", cues[1].text)
        XCTAssertEqual(cues[0], SubtitleParser.activeCue(at: 1.5, in: cues))
        XCTAssertNil(SubtitleParser.activeCue(at: 3.2, in: cues))
        XCTAssertEqual(cues[1], SubtitleParser.activeCue(at: 4.0, in: cues))
    }

    func testParsesWindows1256PersianSrt() throws {
        let encoding = SubtitleParser.stringEncoding(for: "windows-1256")
        let srt = "1\n00:00:01,000 --> 00:00:04,000\nسلام خودرو\n"
        let data = try XCTUnwrap(srt.data(using: encoding))
        let cues = try SubtitleParser.parse(data: data, filename: "fa.srt", encodingName: "windows-1256")
        XCTAssertEqual(1, cues.count)
        XCTAssertEqual("سلام خودرو", cues[0].text)
    }

    func testParsesWebVtt() throws {
        let vtt = """
        WEBVTT

        00:01.000 --> 00:05.000 align:middle
        CarScreen Play WebVTT
        """
        let cues = try SubtitleParser.parse(data: Data(vtt.utf8), filename: "sample.vtt", encodingName: "UTF-8")
        XCTAssertEqual(1, cues.count)
        XCTAssertEqual(1.0, cues[0].startTime, accuracy: 0.01)
        XCTAssertEqual(5.0, cues[0].endTime, accuracy: 0.01)
        XCTAssertEqual("CarScreen Play WebVTT", cues[0].text)
    }

    func testRejectsInvalidOrOversizedSubtitles() {
        XCTAssertThrowsError(try SubtitleParser.parse(data: Data("not a subtitle".utf8), filename: "bad.txt", encodingName: "UTF-8")) { err in
            XCTAssertEqual(err as? SubtitleParserError, .invalidFormat)
        }
        let oversized = Data(repeating: 0x41, count: 2_000_001)
        XCTAssertThrowsError(try SubtitleParser.parse(data: oversized, filename: "big.srt", encodingName: "UTF-8")) { err in
            XCTAssertEqual(err as? SubtitleParserError, .exceedsSizeLimit)
        }
    }
}
