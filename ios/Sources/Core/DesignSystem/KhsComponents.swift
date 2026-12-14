import SwiftUI

public enum KhsCardTone: Sendable {
    case neutral, alt, mint, butter, sky, lilac, dark, lime, success, error

    func style(in c: KhsColorTokens) -> (bg: Color, fg: Color, border: Color?) {
        switch self {
        case .neutral: return (c.surface, c.ink, c.border)
        case .alt: return (c.surfaceAlt, c.ink, nil)
        case .mint: return (c.mint, c.mintInk, nil)
        case .butter: return (c.butter, c.butterInk, nil)
        case .sky: return (c.sky, c.skyInk, nil)
        case .lilac: return (c.lilac, c.lilacInk, nil)
        case .dark: return (c.darkCard, c.darkCardInk, c.isDark ? c.border : nil)
        case .lime: return (c.lime, c.limeInk, nil)
        case .success: return (c.successBg, c.isDark ? c.success : c.mintInk, nil)
        case .error: return (c.errorBg, c.error, c.error.opacity(0.25))
        }
    }
}

public struct KhsCard<Content: View>: View {
    @Environment(\.khsColors) private var colors
    private let tone: KhsCardTone
    private let radius: CGFloat
    private let padding: CGFloat
    private let spacing: CGFloat
    private let content: () -> Content

    public init(
        tone: KhsCardTone = .neutral,
        radius: CGFloat = KhsRadius.card,
        padding: CGFloat = 20,
        spacing: CGFloat = 10,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.tone = tone
        self.radius = radius
        self.padding = padding
        self.spacing = spacing
        self.content = content
    }

    public var body: some View {
        let style = tone.style(in: colors)
        VStack(alignment: .leading, spacing: spacing) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(padding)
        .foregroundStyle(style.fg)
        .background(style.bg, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay {
            if let borderColor = style.border {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            }
        }
    }
}

public struct KhsClickableCard<Content: View>: View {
    @Environment(\.khsColors) private var colors
    private let tone: KhsCardTone
    private let radius: CGFloat
    private let padding: CGFloat
    private let action: () -> Void
    private let content: () -> Content

    public init(
        tone: KhsCardTone = .neutral,
        radius: CGFloat = KhsRadius.card,
        padding: CGFloat = 18,
        action: @escaping () -> Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.tone = tone
        self.radius = radius
        self.padding = padding
        self.action = action
        self.content = content
    }

    public var body: some View {
        Button(action: action) {
            KhsCard(tone: tone, radius: radius, padding: padding, spacing: 8) {
                content()
            }
        }
        .buttonStyle(.plain)
    }
}

public struct KhsPrimaryButton: View {
    @Environment(\.khsColors) private var colors
    @Environment(\.isEnabled) private var isEnabled
    private let title: String
    private let systemImage: String?
    private let action: () -> Void

    public init(_ title: String, systemImage: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .semibold))
                }
                Text(title)
                    .font(KhsFont.labelLarge)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 20)
            .foregroundStyle(isEnabled ? colors.limeInk : colors.muted)
            .background(isEnabled ? colors.lime : colors.surfaceAlt, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

public struct KhsDarkButton: View {
    @Environment(\.khsColors) private var colors
    @Environment(\.isEnabled) private var isEnabled
    private let title: String
    private let systemImage: String?
    private let action: () -> Void

    public init(_ title: String, systemImage: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(KhsFont.labelLarge)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 14)
            .foregroundStyle(isEnabled ? Color.white : colors.muted)
            .background(isEnabled ? Color(hex: 0x161715) : colors.surfaceAlt, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

public struct KhsOutlineButton: View {
    @Environment(\.khsColors) private var colors
    @Environment(\.isEnabled) private var isEnabled
    private let title: String
    private let systemImage: String?
    private let borderColor: Color?
    private let contentColor: Color?
    private let action: () -> Void

    public init(
        _ title: String,
        systemImage: String? = nil,
        borderColor: Color? = nil,
        contentColor: Color? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.borderColor = borderColor
        self.contentColor = contentColor
        self.action = action
    }

    public var body: some View {
        let fg = contentColor ?? colors.ink
        let stroke = borderColor ?? colors.border
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .semibold))
                }
                Text(title)
                    .font(KhsFont.labelLarge)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 14)
            .foregroundStyle(isEnabled ? fg : fg.opacity(0.45))
            .background(Color.clear, in: Capsule())
            .overlay {
                Capsule()
                    .stroke(isEnabled ? stroke : stroke.opacity(0.4), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}

public struct KhsBadge: View {
    @Environment(\.khsColors) private var colors
    private let text: String
    private let containerColor: Color?
    private let contentColor: Color?

    public init(_ text: String, containerColor: Color? = nil, contentColor: Color? = nil) {
        self.text = text
        self.containerColor = containerColor
        self.contentColor = contentColor
    }

    public var body: some View {
        Text(text)
            .font(KhsFont.labelMedium)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .foregroundStyle(contentColor ?? colors.ink)
            .background(containerColor ?? colors.surfaceAlt, in: Capsule())
    }
}

public struct KhsChoiceChip: View {
    @Environment(\.khsColors) private var colors
    private let label: String
    private let selected: Bool
    private let action: () -> Void

    public init(_ label: String, selected: Bool, action: @escaping () -> Void) {
        self.label = label
        self.selected = selected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(label)
                .font(KhsFont.labelMedium)
                .lineLimit(1)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .frame(minHeight: 40)
                .foregroundStyle(selected ? colors.limeInk : colors.ink)
                .background(selected ? colors.lime : colors.surface, in: Capsule())
                .overlay {
                    if !selected {
                        Capsule().stroke(colors.border, lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
    }
}

public struct KhsTextField: View {
    @Environment(\.khsColors) private var colors
    @FocusState private var focused: Bool
    private let title: String
    @Binding private var text: String
    private let placeholder: String
    private let keyboardType: UIKeyboardType
    private let submitLabel: SubmitLabel
    private let onSubmit: () -> Void

    public init(
        _ title: String,
        text: Binding<String>,
        placeholder: String = "",
        keyboardType: UIKeyboardType = .default,
        submitLabel: SubmitLabel = .done,
        onSubmit: @escaping () -> Void = {}
    ) {
        self.title = title
        self._text = text
        self.placeholder = placeholder
        self.keyboardType = keyboardType
        self.submitLabel = submitLabel
        self.onSubmit = onSubmit
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !title.isEmpty {
                Text(title)
                    .font(KhsFont.labelMedium)
                    .foregroundStyle(focused ? colors.focus : colors.muted)
            }
            TextField(placeholder, text: $text)
                .font(KhsFont.bodyMedium)
                .foregroundStyle(colors.ink)
                .keyboardType(keyboardType)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(submitLabel)
                .focused($focused)
                .onSubmit(onSubmit)
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(colors.surface, in: RoundedRectangle(cornerRadius: KhsRadius.md, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: KhsRadius.md, style: .continuous)
                        .stroke(focused ? colors.focus : colors.border, lineWidth: focused ? 1.5 : 1)
                }
        }
    }
}

public struct KhsStatusBanner: View {
    @Environment(\.khsColors) private var colors
    private let text: String
    private let tone: KhsCardTone
    private let actionLabel: String?
    private let onAction: (() -> Void)?

    public init(_ text: String, tone: KhsCardTone = .sky, actionLabel: String? = nil, onAction: (() -> Void)? = nil) {
        self.text = text
        self.tone = tone
        self.actionLabel = actionLabel
        self.onAction = onAction
    }

    public var body: some View {
        let style = tone.style(in: colors)
        HStack(spacing: 12) {
            Text(text)
                .font(KhsFont.bodySmall)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let actionLabel, let onAction {
                Button(action: onAction) {
                    Text(actionLabel)
                        .font(KhsFont.labelMedium)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .foregroundStyle(style.fg)
        .background(style.bg, in: RoundedRectangle(cornerRadius: KhsRadius.md, style: .continuous))
        .overlay {
            if let border = style.border {
                RoundedRectangle(cornerRadius: KhsRadius.md, style: .continuous)
                    .stroke(border, lineWidth: 1)
            }
        }
    }
}

public struct InfoCard: View {
    @Environment(\.khsColors) private var colors
    private let title: String
    private let bodyText: String
    private let tone: KhsCardTone
    private let badge: String?

    public init(title: String, body: String, tone: KhsCardTone = .neutral, badge: String? = nil) {
        self.title = title
        self.bodyText = body
        self.tone = tone
        self.badge = badge
    }

    public var body: some View {
        KhsCard(tone: tone) {
            if let badge {
                KhsBadge(
                    badge,
                    containerColor: tone == .dark ? colors.lime : colors.surfaceAlt,
                    contentColor: tone == .dark ? colors.limeInk : colors.ink
                )
            }
            Text(title)
                .font(KhsFont.titleMedium)
            Text(bodyText)
                .font(KhsFont.bodyMedium)
                .opacity(0.84)
        }
    }
}

public struct SectionTitle: View {
    private let text: String
    public init(_ text: String) { self.text = text }
    public var body: some View {
        Text(text)
            .font(KhsFont.headlineSmall)
    }
}
