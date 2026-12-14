import Foundation

public struct PlaylistEntry: Equatable, Codable, Identifiable, Sendable {
    public var id: String { uri }
    public let uri: String
    public let title: String

    public init(uri: String, title: String) {
        self.uri = uri
        self.title = title
    }
}

public enum PlaylistParserError: LocalizedError, Equatable {
    case exceedsSizeLimit
    case hlsPlaylistUnsupported
    case exceedsEntryLimit

    public var errorDescription: String? {
        switch self {
        case .exceedsSizeLimit:
            return "Playlist exceeds 2 MB"
        case .hlsPlaylistUnsupported:
            return "This is HLS: open its URL as a video instead of importing it as a playlist."
        case .exceedsEntryLimit:
            return "Playlist exceeds 1000 entries"
        }
    }
}

public enum PlaylistParser {
    private static let allowedSchemes: Set<String> = ["http", "https", "content"]
    private static let hasSchemeRegex = try! NSRegularExpression(pattern: "^[A-Za-z][A-Za-z0-9+.-]*:")

    public static func parse(_ text: String, baseUrl: String? = nil) throws -> [PlaylistEntry] {
        guard text.count <= 2_000_000 else {
            throw PlaylistParserError.exceedsSizeLimit
        }
        guard !text.contains("#EXT-X-") else {
            throw PlaylistParserError.hlsPlaylistUnsupported
        }

        let cleaned = text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
        let base = baseUrl.flatMap(URL.init(string:))
        var pendingTitle: String?
        var entries: [PlaylistEntry] = []

        for rawLine in cleaned.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.hasPrefix("#EXTINF:") {
                if let commaIndex = line.firstIndex(of: ",") {
                    let afterComma = line[line.index(after: commaIndex)...]
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    pendingTitle = String(afterComma.prefix(160))
                } else {
                    pendingTitle = ""
                }
            } else if !line.isEmpty && !line.hasPrefix("#") {
                let range = NSRange(line.startIndex..<line.endIndex, in: line)
                let isAbsolute = hasSchemeRegex.firstMatch(in: line, range: range) != nil

                let resolved: URL?
                if isAbsolute {
                    resolved = URL(string: line)
                } else if let base {
                    resolved = URL(string: line, relativeTo: base)?.absoluteURL
                } else {
                    resolved = nil
                }

                if let resolved,
                   let scheme = resolved.scheme?.lowercased(),
                   allowedSchemes.contains(scheme) {
                    let title = (pendingTitle?.isEmpty == false) ? pendingTitle! : "Video \(entries.count + 1)"
                    entries.append(PlaylistEntry(uri: resolved.absoluteString, title: title))
                }
                pendingTitle = nil

                if entries.count > 1000 {
                    throw PlaylistParserError.exceedsEntryLimit
                }
            }
        }

        return entries
    }
}
