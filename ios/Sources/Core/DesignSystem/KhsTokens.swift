import SwiftUI

/// KHS / Binosha Design System v1.1 — "Friendly by design. Bold by nature."
public enum KhsRadius {
    public static let sm: CGFloat = 12
    public static let md: CGFloat = 20
    public static let card: CGFloat = 28
    public static let feature: CGFloat = 40
    public static let pill: CGFloat = 999
}

public struct KhsColorTokens: Equatable, Sendable {
    public let isDark: Bool
    public let lime: Color
    public let limeHover: Color
    public let limeInk: Color
    public let ink: Color
    public let canvas: Color
    public let surface: Color
    public let surfaceAlt: Color
    public let border: Color
    public let muted: Color
    public let mint: Color
    public let mintInk: Color
    public let butter: Color
    public let butterInk: Color
    public let sky: Color
    public let skyInk: Color
    public let lilac: Color
    public let lilacInk: Color
    public let darkCard: Color
    public let darkCardInk: Color
    public let darkCardMuted: Color
    public let success: Color
    public let successBg: Color
    public let warning: Color
    public let warningBg: Color
    public let error: Color
    public let errorBg: Color
    public let focus: Color

    public static let light = KhsColorTokens(
        isDark: false,
        lime: Color(hex: 0xD4FA56),
        limeHover: Color(hex: 0xBDE73F),
        limeInk: Color(hex: 0x161715),
        ink: Color(hex: 0x161715),
        canvas: Color(hex: 0xF5F5F2),
        surface: Color(hex: 0xFFFFFF),
        surfaceAlt: Color(hex: 0xE8E9E4),
        border: Color(hex: 0xD9DCD5),
        muted: Color(hex: 0x555A51),
        mint: Color(hex: 0xC9EDCF),
        mintInk: Color(hex: 0x163C26),
        butter: Color(hex: 0xF8E58D),
        butterInk: Color(hex: 0x514116),
        sky: Color(hex: 0xB9DDF5),
        skyInk: Color(hex: 0x173C57),
        lilac: Color(hex: 0xDED3F7),
        lilacInk: Color(hex: 0x443567),
        darkCard: Color(hex: 0x161715),
        darkCardInk: Color(hex: 0xFFFFFF),
        darkCardMuted: Color(hex: 0xBAC0B5),
        success: Color(hex: 0x216B43),
        successBg: Color(hex: 0xC9EDCF),
        warning: Color(hex: 0x885300),
        warningBg: Color(hex: 0xF8E58D),
        error: Color(hex: 0xB42318),
        errorBg: Color(hex: 0xFCE4E2),
        focus: Color(hex: 0x2A5AC8)
    )

    public static let dark = KhsColorTokens(
        isDark: true,
        lime: Color(hex: 0xD4FA56),
        limeHover: Color(hex: 0xBDE73F),
        limeInk: Color(hex: 0x161715),
        ink: Color(hex: 0xF7F8F5),
        canvas: Color(hex: 0x10110F),
        surface: Color(hex: 0x1C1E1A),
        surfaceAlt: Color(hex: 0x2A2D27),
        border: Color(hex: 0x3F453A),
        muted: Color(hex: 0xBAC0B5),
        mint: Color(hex: 0x1B3324),
        mintInk: Color(hex: 0xC9EDCF),
        butter: Color(hex: 0x362E14),
        butterInk: Color(hex: 0xF8E58D),
        sky: Color(hex: 0x162C3D),
        skyInk: Color(hex: 0xB9DDF5),
        lilac: Color(hex: 0x2B233F),
        lilacInk: Color(hex: 0xDED3F7),
        darkCard: Color(hex: 0x252822),
        darkCardInk: Color(hex: 0xF7F8F5),
        darkCardMuted: Color(hex: 0xBAC0B5),
        success: Color(hex: 0x7BE5A8),
        successBg: Color(hex: 0x173323),
        warning: Color(hex: 0xF8D068),
        warningBg: Color(hex: 0x362B12),
        error: Color(hex: 0xFF8A80),
        errorBg: Color(hex: 0x3D1917),
        focus: Color(hex: 0x7AA2F7)
    )
}

public enum KhsFont {
    public static func regular(_ size: CGFloat) -> Font { .custom("Estedad-Regular", size: size) }
    public static func medium(_ size: CGFloat) -> Font { .custom("Estedad-Medium", size: size) }
    public static func semiBold(_ size: CGFloat) -> Font { .custom("Estedad-SemiBold", size: size) }
    public static func bold(_ size: CGFloat) -> Font { .custom("Estedad-Bold", size: size) }
    public static func extraBold(_ size: CGFloat) -> Font { .custom("Estedad-ExtraBold", size: size) }

    public static let displaySmall = extraBold(32)
    public static let headlineLarge = bold(28)
    public static let headlineMedium = bold(24)
    public static let headlineSmall = bold(20)
    public static let titleLarge = bold(18)
    public static let titleMedium = semiBold(16)
    public static let titleSmall = semiBold(14)
    public static let bodyLarge = regular(16)
    public static let bodyMedium = regular(14)
    public static let bodySmall = regular(12)
    public static let labelLarge = semiBold(14)
    public static let labelMedium = semiBold(12)
    public static let labelSmall = medium(11)
}

private struct KhsColorsKey: EnvironmentKey {
    static let defaultValue: KhsColorTokens = .light
}

public extension EnvironmentValues {
    var khsColors: KhsColorTokens {
        get { self[KhsColorsKey.self] }
        set { self[KhsColorsKey.self] = newValue }
    }
}

public extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

public extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}

public enum BuildConfig {
    public static var drivingLockEnforced: Bool {
        #if DRIVING_LOCK
        return true
        #else
        return false
        #endif
    }

    public static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    }

    public static var appDisplayName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String
            ?? "CarScreen Play"
    }
}
