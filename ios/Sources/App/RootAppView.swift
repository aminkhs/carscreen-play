import SwiftUI

public enum AppRoute: String, Hashable, CaseIterable {
    case home = "Home"
    case carSetup = "CarPlay"
    case videos = "Videos"
    case settings = "Settings"
    case browser = "YouTube & Browser"
    case airPlay = "AirPlay & Screen"
    case diagnostics = "Diagnostics"
    case testDisplay = "Test Display"

    var isPrimaryTab: Bool {
        switch self {
        case .home, .carSetup, .videos, .settings: return true
        default: return false
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .carSetup: return "car.fill"
        case .videos: return "play.fill"
        case .settings: return "gearshape.fill"
        case .browser: return "globe"
        case .airPlay: return "airplayvideo"
        case .diagnostics: return "waveform.path.ecg"
        case .testDisplay: return "display"
        }
    }
}

public struct RootAppView: View {
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.scenePhase) private var scenePhase

    @ObservedObject private var settingsStore = AppSettingsStore.shared
    @ObservedObject private var playerStore = SharedPlayer.shared
    @ObservedObject private var carPlayState = CarPlayConnectionState.shared
    @ObservedObject private var diagnosticsStore = DiagnosticsStore.shared
    @ObservedObject private var displayMonitor = ExternalDisplayMonitor.shared

    @State private var route: AppRoute
    @State private var isFullscreen: Bool = false
    @State private var toastMessage: String?

    public init(initialRoute: AppRoute = .home) {
        _route = State(initialValue: initialRoute)
    }

    private var effectiveDark: Bool {
        switch settingsStore.settings.theme {
        case .light: return false
        case .dark: return true
        case .system: return systemScheme == .dark
        }
    }

    private var colors: KhsColorTokens {
        effectiveDark ? .dark : .light
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            colors.canvas.ignoresSafeArea()

            VStack(spacing: 0) {
                if !isFullscreen {
                    topBar
                }

                activeScreen
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if !isFullscreen {
                    bottomBar
                }
            }

            if let toastMessage {
                KhsStatusBanner(toastMessage, tone: .dark)
                    .padding(.horizontal, 20)
                    .padding(.bottom, isFullscreen ? 24 : 96)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .environment(\.khsColors, colors)
        .preferredColorScheme(
            settingsStore.settings.theme == .system ? nil : (effectiveDark ? .dark : .light)
        )
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                CoreLocationSpeedGuard.shared.refreshAvailability()
                diagnosticsStore.refresh()
            }
        }
        .onChange(of: route) { _, newRoute in
            if newRoute == .diagnostics {
                diagnosticsStore.refresh()
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            if !route.isPrimaryTab {
                Button {
                    navigate(to: .home)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(colors.ink)
                        .frame(width: 38, height: 38)
                        .background(colors.surface, in: Circle())
                        .overlay(Circle().stroke(colors.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back")
            }

            Text(BuildConfig.appDisplayName)
                .font(KhsFont.extraBold(15))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(colors.lime)
                .padding(.horizontal, 13)
                .padding(.vertical, 8)
                .background(Color(hex: 0x161715), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            KhsBadge("v\(BuildConfig.appVersion)")
                .fixedSize(horizontal: true, vertical: false)

            Spacer(minLength: 4)

            Button {
                Task {
                    let msg = await ScreenshotService.captureKeyWindowAndSave()
                    showToast(msg)
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "camera")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Capture")
                        .font(KhsFont.labelMedium)
                        .lineLimit(1)
                }
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(colors.ink)
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
                .background(colors.surface, in: Capsule())
                .overlay(Capsule().stroke(colors.border, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private var activeScreen: some View {
        switch route {
        case .home:
            HomeDashboardView(
                carPlayConnected: carPlayState.isConnected,
                playlistCount: playerStore.entries.count,
                airPlayActive: displayMonitor.hasExternalDisplay,
                observationCount: diagnosticsStore.observations.count,
                onNavigate: navigate(to:)
            )
        case .carSetup:
            CarSetupView(onOpenBrowser: { navigate(to: .browser) })
        case .videos:
            PlaybackView(isFullscreen: $isFullscreen)
        case .browser:
            BrowserView(isFullscreen: $isFullscreen)
        case .airPlay:
            AirPlayScreenView()
        case .diagnostics:
            DiagnosticsView()
        case .testDisplay:
            TestDisplayView(onOpenVideos: { navigate(to: .videos) })
        case .settings:
            SettingsView(onOpenDiagnostics: { navigate(to: .diagnostics) })
        }
    }

    private var bottomBar: some View {
        let primaryTabs: [AppRoute] = [.home, .carSetup, .videos, .settings]
        return HStack(spacing: 4) {
            ForEach(primaryTabs, id: \.self) { tab in
                let active = route == tab
                Button {
                    navigate(to: tab)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 16, weight: .semibold))
                        if active {
                            Text(tab.rawValue)
                                .font(KhsFont.labelMedium)
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                    }
                    .frame(minHeight: 44)
                    .padding(.horizontal, active ? 16 : 12)
                    .foregroundStyle(active ? colors.limeInk : colors.muted)
                    .background(active ? colors.lime : Color.clear, in: Capsule())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: active ? nil : .infinity)
                .layoutPriority(active ? 1 : 0)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(colors.surface, in: RoundedRectangle(cornerRadius: KhsRadius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KhsRadius.card, style: .continuous)
                .stroke(colors.border, lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }

    private func navigate(to destination: AppRoute) {
        isFullscreen = false
        route = destination
    }

    private func showToast(_ text: String) {
        withAnimation(.easeOut(duration: 0.2)) {
            toastMessage = text
        }
        Task {
            try? await Task.sleep(for: .seconds(2.5))
            await MainActor.run {
                withAnimation(.easeIn(duration: 0.2)) {
                    if toastMessage == text { toastMessage = nil }
                }
            }
        }
    }
}
