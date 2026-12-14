import Foundation

public struct SubtitleCue: Equatable, Sendable {
    public let index: Int
    public let startTime: TimeInterval
    public let endTime: TimeInterval
    public let text: String

    public init(index: Int, startTime: TimeInterval, endTime: TimeInterval, text: String) {
        self.index = index
        self.startTime = startTime
        self.endTime = endTime
        self.text = text
    }
}

public enum SubtitleParserError: LocalizedError, Equatable {
    case exceedsSizeLimit
    case unsupportedEncoding
    case invalidFormat

    public var errorDescription: String? {
        switch self {
        case .exceedsSizeLimit:
            return "Subtitle exceeds 2 MB"
        case .unsupportedEncoding:
            return "Unable to decode subtitle with selected encoding"
        case .invalidFormat:
            return "Choose a valid SRT or WebVTT subtitle"
        }
    }
}

public enum SubtitleParser {
    private static let htmlTagRegex = try! NSRegularExpression(pattern: "<[^>]+>")

    public static func stringEncoding(for name: String) -> String.Encoding {
        let lower = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if lower == "windows-1256" || lower == "cp1256" {
            let cfEncoding = CFStringEncoding(CFStringEncodings.windowsArabic.rawValue)
            let nsEncoding = CFStringConvertEncodingToNSStringEncoding(cfEncoding)
            return String.Encoding(rawValue: nsEncoding)
        }
        return .utf8
    }

    public static func parse(data: Data, filename: String? = nil, encodingName: String = "UTF-8") throws -> [SubtitleCue] {
        guard data.count <= 2_000_000 else {
            throw SubtitleParserError.exceedsSizeLimit
        }

        let encoding = stringEncoding(for: encodingName)
        guard var text = String(data: data, encoding: encoding) ?? String(data: data, encoding: .utf8) else {
            throw SubtitleParserError.unsupportedEncoding
        }

        if text.hasPrefix("\u{FEFF}") {
            text.removeFirst()
        }

        let isVtt = (filename?.lowercased().hasSuffix(".vtt") == true)
            || text.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("WEBVTT")
        guard isVtt || text.contains("-->") else {
            throw SubtitleParserError.invalidFormat
        }

        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")

        let blocks = normalized.components(separatedBy: "\n\n")
        var cues: [SubtitleCue] = []

        for block in blocks {
            let lines = block
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map { String($0).trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            guard !lines.isEmpty else { continue }

            // Skip WEBVTT header / NOTE / STYLE blocks
            if lines[0].hasPrefix("WEBVTT") || lines[0].hasPrefix("NOTE") || lines[0].hasPrefix("STYLE") {
                continue
            }

            guard let arrowIndex = lines.firstIndex(where: { $0.contains("-->") }) else {
                continue
            }

            let timingLine = lines[arrowIndex]
            let parts = timingLine.components(separatedBy: "-->")
            guard parts.count >= 2 else { continue }

            let startRaw = parts[0].trimmingCharacters(in: .whitespaces)
            let endRaw = parts[1]
                .trimmingCharacters(in: .whitespaces)
                .split(separator: " ")
                .first
                .map(String.init) ?? ""

            guard let start = parseTimestamp(startRaw),
                  let end = parseTimestamp(endRaw),
                  end >= start else {
                continue
            }

            let bodyLines = lines[(arrowIndex + 1)...]
            let rawText = bodyLines.joined(separator: "\n")
            let stripped = stripHTMLTags(rawText).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !stripped.isEmpty else { continue }

            cues.append(SubtitleCue(index: cues.count + 1, startTime: start, endTime: end, text: stripped))
        }

        return cues.sorted { $0.startTime < $1.startTime }
    }

    public static func activeCue(at time: TimeInterval, in cues: [SubtitleCue]) -> SubtitleCue? {
        // Binary search or simple scan (cues are usually <= 3000)
        for cue in cues {
            if time >= cue.startTime && time <= cue.endTime {
                return cue
            }
            if cue.startTime > time {
                break
            }
        }
        return nil
    }

    private static func parseTimestamp(_ value: String) -> TimeInterval? {
        let cleaned = value.replacingOccurrences(of: ",", with: ".")
        let components = cleaned.split(separator: ":").map(String.init)
        switch components.count {
        case 3:
            guard let h = Double(components[0]),
                  let m = Double(components[1]),
                  let s = Double(components[2]) else { return nil }
            return h * 3600.0 + m * 60.0 + s
        case 2:
            guard let m = Double(components[0]),
                  let s = Double(components[1]) else { return nil }
            return m * 60.0 + s
        default:
            return nil
        }
    }

    private static func stripHTMLTags(_ input: String) -> String {
        let range = NSRange(input.startIndex..<input.endIndex, in: input)
        return htmlTagRegex.stringByReplacingMatches(in: input, range: range, withTemplate: "")
    }
}
