import Foundation

public enum BrowserUrlPolicyError: LocalizedError, Equatable {
    case emptyOrTooLong
    case unsupportedScheme

    public var errorDescription: String? {
        switch self {
        case .emptyOrTooLong:
            return "Enter a website address or search."
        case .unsupportedScheme:
            return "Only HTTP and HTTPS websites are supported. Local files and script URLs are blocked."
        }
    }
}

public enum BrowserUrlPolicy {
    public static let youtube = "https://m.youtube.com/"
    public static let youtubeSignIn = "https://accounts.google.com/ServiceLogin?service=youtube&passive=true&continue=https%3A%2F%2Fm.youtube.com%2F"
    public static let helpAssetName = "browser-help"

    private static let schemeRegex = try! NSRegularExpression(pattern: "^[A-Za-z][A-Za-z0-9+.-]*:")

    public static func normalize(_ input: String) throws -> String {
        let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, value.count <= 8192 else {
            throw BrowserUrlPolicyError.emptyOrTooLong
        }

        let range = NSRange(value.startIndex..<value.endIndex, in: value)
        let hasScheme = schemeRegex.firstMatch(in: value, range: range) != nil

        let candidate: String
        if hasScheme {
            candidate = value
        } else if value.contains(" ") || (!value.contains(".") && !value.hasPrefix("localhost")) {
            let encoded = encodeSearchQuery(value)
            candidate = "https://www.google.com/search?q=\(encoded)"
        } else {
            candidate = "https://\(value)"
        }

        guard isWebUrl(candidate), let url = URL(string: candidate) else {
            throw BrowserUrlPolicyError.unsupportedScheme
        }
        return url.absoluteString
    }

    public static func isWebUrl(_ value: String) -> Bool {
        guard let components = URLComponents(string: value),
              let scheme = components.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = components.host,
              !host.isEmpty,
              components.percentEncodedUser == nil,
              components.percentEncodedPassword == nil else {
            return false
        }
        return true
    }

    public static func requiresAccountBrowser(_ value: String) -> Bool {
        guard let host = URLComponents(string: value)?.host?.lowercased() else {
            return false
        }
        return host == "accounts.google.com" || host == "accounts.youtube.com"
    }

    private static func encodeSearchQuery(_ query: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._*")
        return query
            .addingPercentEncoding(withAllowedCharacters: allowed.union(.init(charactersIn: " ")))?
            .replacingOccurrences(of: " ", with: "+")
            ?? ""
    }
}
