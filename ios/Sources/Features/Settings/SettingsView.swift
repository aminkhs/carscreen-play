import SwiftUI

public struct SettingsView: View {
    @Environment(\.khsColors) private var colors
    @ObservedObject private var settingsStore = AppSettingsStore.shared

    @State private var resetConfirmed: Bool = false

    public let onOpenDiagnostics: () -> Void

    public init(onOpenDiagnostics: @escaping () -> Void) {
        self.onOpenDiagnostics = onOpenDiagnostics
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Settings")
                        .font(KhsFont.headlineMedium)
                        .foregroundStyle(colors.ink)
                    Text("KHS appearance, playback ceiling, Persian subtitles & diagnostics.")
                        .font(KhsFont.bodyMedium)
                        .foregroundStyle(colors.muted)
                }

                KhsCard(tone: .neutral) {
                    Text("Appearance")
                        .font(KhsFont.titleMedium)

                    HStack(spacing: 8) {
                        ForEach(ThemeMode.allCases, id: \.self) { mode in
                            KhsChoiceChip(mode.rawValue, selected: settingsStore.settings.theme == mode) {
                                settingsStore.settings.theme = mode
                            }
                        }
                    }
                }

                KhsCard(tone: .neutral) {
                    Text("Playback & Subtitles")
                        .font(KhsFont.titleMedium)

                    Text("HLS Quality Ceiling")
                        .font(KhsFont.labelMedium)
                        .foregroundStyle(colors.muted)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(QualityCeiling.allCases, id: \.self) { q in
                                KhsChoiceChip(q.rawValue, selected: settingsStore.settings.qualityCeiling == q) {
                                    settingsStore.settings.qualityCeiling = q
                                }
                            }
                        }
                    }

                    Text("Subtitle Language")
                        .font(KhsFont.labelMedium)
                        .foregroundStyle(colors.muted)
                    HStack(spacing: 8) {
                        ForEach(["fa", "en", "ar"], id: \.self) { lang in
                            KhsChoiceChip(lang.uppercased(), selected: settingsStore.settings.subtitleLanguage == lang) {
                                settingsStore.settings.subtitleLanguage = lang
                            }
                        }
                    }

                    Text("Subtitle Text Encoding")
                        .font(KhsFont.labelMedium)
                        .foregroundStyle(colors.muted)
                    HStack(spacing: 8) {
                        ForEach(["UTF-8", "windows-1256"], id: \.self) { enc in
                            KhsChoiceChip(enc, selected: settingsStore.settings.subtitleEncoding == enc) {
                                settingsStore.settings.subtitleEncoding = enc
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Subtitle Size")
                                .font(KhsFont.labelMedium)
                                .foregroundStyle(colors.muted)
                            Spacer()
                            Text("\(Int(settingsStore.settings.subtitleFontSize)) pt")
                                .font(KhsFont.labelMedium)
                        }
                        Slider(value: $settingsStore.settings.subtitleFontSize, in: 14...28, step: 1)
                            .tint(colors.lime)
                    }
                }

                KhsCard(tone: .neutral) {
                    Text("Vehicle & Test Stream")
                        .font(KhsFont.titleMedium)

                    KhsTextField("Vehicle / Head Unit", text: $settingsStore.settings.vehicleModel, placeholder: "CarPlay Head Unit")
                    KhsTextField(
                        "Default Test Stream URL",
                        text: $settingsStore.settings.testStreamURL,
                        placeholder: "https://.../master.m3u8",
                        keyboardType: .URL
                    )
                }

                KhsCard(tone: .lilac) {
                    Text("Diagnostics & Reset")
                        .font(KhsFont.titleMedium)
                    KhsDarkButton("Open CarPlay Diagnostics", systemImage: "waveform.path.ecg") {
                        onOpenDiagnostics()
                    }
                    KhsOutlineButton("Reset Settings & Display Defaults", systemImage: "arrow.counterclockwise", borderColor: colors.lilacInk, contentColor: colors.lilacInk) {
                        settingsStore.reset()
                        SharedCarDisplayStore.shared.reset()
                        resetConfirmed = true
                    }
                    if resetConfirmed {
                        Text("Settings restored to KHS defaults.")
                            .font(KhsFont.bodySmall)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }
}
