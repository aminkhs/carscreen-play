import Photos
import SwiftUI

public struct CarSetupView: View {
    @Environment(\.khsColors) private var colors
    @Environment(\.scenePhase) private var scenePhase

    @ObservedObject private var carPlayState = CarPlayConnectionState.shared
    @ObservedObject private var displayStore = SharedCarDisplayStore.shared
    @ObservedObject private var speedGuard = CoreLocationSpeedGuard.shared

    @State private var photosAuthorized: Bool = false

    public let onOpenBrowser: () -> Void

    public init(onOpenBrowser: @escaping () -> Void) {
        self.onOpenBrowser = onOpenBrowser
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                connectionHeroCard
                permissionsCard
                carDisplaySettingsCard
                SectionTitle("Setup steps")
                setupSteps
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .onAppear { refreshPermissions() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                refreshPermissions()
                speedGuard.refreshAvailability()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("CarPlay setup")
                .font(KhsFont.headlineMedium)
                .foregroundStyle(colors.ink)
            Text(
                carPlayState.isConnected
                    ? "Apple CarPlay scene is currently active."
                    : "Connect to a CarPlay vehicle or open Simulator I/O → External Displays → CarPlay."
            )
            .font(KhsFont.bodyMedium)
            .foregroundStyle(colors.muted)
        }
    }

    private var connectionHeroCard: some View {
        let connected = carPlayState.isConnected
        let externalDisplays = ExternalDisplayMonitor.shared.externalDisplayCount
        return KhsCard(tone: connected ? .success : .sky) {
            HStack {
                KhsBadge(
                    connected ? "CARPLAY CONNECTED" : "SIMULATOR & DEVICE READY",
                    containerColor: connected ? colors.success : colors.skyInk,
                    contentColor: .white
                )
                Spacer()
                Button {
                    refreshPermissions()
                    speedGuard.refreshAvailability()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16, weight: .semibold))
                }
                .buttonStyle(.plain)
            }

            Text(connected ? "CarPlay session active" : "Ready for Apple CarPlay & AirPlay")
                .font(KhsFont.titleLarge)

            Text(
                "Scene manifest: Phone + CPTemplateApplicationScene\nCarPlay Video (iOS 26.4+): \(carPlayState.supportsVideoPlayback ? "Supported" : "Waiting / Entitlement required")\nExternal displays detected: \(externalDisplays)\nEntitlements: Personal Team builds run on iPhone; real CarPlay display requires Apple-approved CarScreenPlay-CarPlay-Video.entitlements."
            )
            .font(KhsFont.bodySmall)
        }
    }

    private var permissionsCard: some View {
        let hasLoc = speedGuard.hasLocationPermission
        let allGranted = photosAuthorized && hasLoc
        return KhsCard(tone: .neutral) {
            Text("Permissions")
                .font(KhsFont.titleMedium)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    permissionPill("Photos / Files", granted: photosAuthorized)
                    permissionPill("GPS Location", granted: hasLoc)
                    permissionPill("CarPlay Audio", granted: true)
                }
            }

            KhsPrimaryButton(allGranted ? "All permissions granted ✓" : "Allow Photos & GPS Location") {
                requestPermissions()
            }
            .disabled(allGranted)
        }
    }

    private var carDisplaySettingsCard: some View {
        let d = displayStore.display
        let limit = Int(SpeedLockPolicy.limitKmh)
        return KhsCard(tone: .neutral) {
            HStack {
                Text("Car screen display")
                    .font(KhsFont.titleLarge)
                Spacer()
                KhsBadge("LIVE SYNC", containerColor: colors.mint, contentColor: colors.mintInk)
            }

            Text("Changes sync live across iPhone, CarPlay Display tab, and the Now Playing side card.")
                .font(KhsFont.bodySmall)
                .foregroundStyle(colors.muted)

            CarScreenMiniPreview(display: d)

            choiceRow(
                title: "Video position",
                options: CarLayout.allCases,
                selected: d.layout,
                label: { $0.label }
            ) { value in
                displayStore.update { $0.layout = value }
            }

            if d.layout != .full {
                choiceRow(
                    title: "Video width",
                    options: CarDisplay.panelSizes,
                    selected: d.panelPercent,
                    label: { "\($0)%" }
                ) { value in
                    displayStore.update { $0.panelPercent = value }
                }
            }

            choiceRow(
                title: "Side card next to Apple Maps / Waze",
                options: CarDisplay.cardRates,
                selected: d.cardFps,
                label: { CarDisplay.cardLabel($0) }
            ) { value in
                displayStore.update { $0.cardFps = value }
            }

            Text("Updates MPNowPlayingInfoCenter artwork with live video frames (1–4 fps) or keeps a still frame.")
                .font(KhsFont.bodySmall)
                .foregroundStyle(colors.muted)

            choiceRow(
                title: "Picture fit",
                options: CarFit.allCases,
                selected: d.fit,
                label: { $0.label }
            ) { value in
                displayStore.update { $0.fit = value }
            }

            Text(d.fit.hint)
                .font(KhsFont.bodySmall)
                .foregroundStyle(colors.muted)

            if d.layout != .full {
                Toggle(isOn: Binding(
                    get: { d.browserBeside },
                    set: { on in displayStore.update { $0.browserBeside = on } }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Browser on the other side")
                            .font(KhsFont.titleSmall)
                        Text("Show a website next to the video on external displays")
                            .font(KhsFont.bodySmall)
                            .foregroundStyle(colors.muted)
                    }
                }
                .tint(colors.lime)
            }

            Divider().overlay(colors.border)

            if BuildConfig.drivingLockEnforced {
                HStack {
                    Text("Driving lock")
                        .font(KhsFont.titleSmall)
                    Spacer()
                    KhsBadge("ALWAYS ON · \(limit) KM/H", containerColor: colors.butter, contentColor: colors.butterInk)
                }
                Text("Above \(limit) km/h (GPS speed), the CarPlay side card and external car surface switch to audio-only while playback continues.")
                    .font(KhsFont.bodySmall)
                    .foregroundStyle(colors.muted)
            } else {
                Toggle(isOn: Binding(
                    get: { d.safetyLock },
                    set: { on in displayStore.update { $0.safetyLock = on } }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Driving lock")
                            .font(KhsFont.titleSmall)
                        Text("Audio only above \(limit) km/h (GPS). Off by default in Personal build.")
                            .font(KhsFont.bodySmall)
                            .foregroundStyle(colors.muted)
                    }
                }
                .tint(colors.lime)
            }
        }
    }

    private var setupSteps: some View {
        VStack(spacing: 14) {
            KhsCard(tone: .mint) {
                KhsBadge("STEP 01", containerColor: colors.mintInk, contentColor: .white)
                Text("Test in Xcode CarPlay Simulator")
                    .font(KhsFont.titleMedium)
                Text("Run on iPhone Simulator, then open Simulator menu → I/O → External Displays → CarPlay to inspect Videos, Now Playing (+15s), and Display tabs.")
                    .font(KhsFont.bodyMedium)
            }

            KhsCard(tone: .butter) {
                KhsBadge("STEP 02", containerColor: colors.butterInk, contentColor: .white)
                Text("Enable CarPlay Video Entitlement for Real iPhone")
                    .font(KhsFont.titleMedium)
                Text("Free 7-day Personal Apple IDs cannot show apps on a physical car screen. With a paid Apple Developer account, request CarPlay Video App approval at developer.apple.com/contact/carplay/ and set CODE_SIGN_ENTITLEMENTS to Config/CarScreenPlay-CarPlay-Video.entitlements (or CarScreenPlay-CarPlay.entitlements for audio-only).")
                    .font(KhsFont.bodyMedium)
            }

            KhsCard(tone: .sky) {
                KhsBadge("STEP 03", containerColor: colors.skyInk, contentColor: .white)
                Text("AirPlay Video & External Display")
                    .font(KhsFont.titleMedium)
                Text("Use the AirPlay picker in Watch Videos or AirPlay & Screen to stream video directly to CarPlay Video / Apple TV / external HDMI head units.")
                    .font(KhsFont.bodyMedium)
            }

            KhsCard(tone: .dark) {
                KhsBadge("STEP 04", containerColor: colors.lime, contentColor: colors.limeInk)
                Text("Sign in to YouTube on iPhone")
                    .font(KhsFont.titleMedium)
                Text("Sign in once inside this app's embedded WKWebView browser; cookies persist in WKWebsiteDataStore.default().")
                    .font(KhsFont.bodyMedium)
                    .foregroundStyle(colors.darkCardMuted)
                KhsPrimaryButton("Open browser & sign in", systemImage: "globe") {
                    onOpenBrowser()
                }
            }
        }
    }

    private func permissionPill(_ name: String, granted: Bool) -> some View {
        KhsBadge(
            granted ? "\(name) ✓" : "\(name) · needed",
            containerColor: granted ? colors.successBg : colors.warningBg,
            contentColor: granted ? (colors.isDark ? colors.success : colors.mintInk) : (colors.isDark ? colors.warning : colors.butterInk)
        )
    }

    private func choiceRow<T: Hashable>(
        title: String,
        options: [T],
        selected: T,
        label: @escaping (T) -> String,
        onPick: @escaping (T) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(KhsFont.titleSmall)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { option in
                        KhsChoiceChip(label(option), selected: option == selected) {
                            onPick(option)
                        }
                    }
                }
            }
        }
    }

    private func refreshPermissions() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        photosAuthorized = (status == .authorized || status == .limited)
    }

    private func requestPermissions() {
        speedGuard.requestPermission()
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
            Task { @MainActor in
                photosAuthorized = (status == .authorized || status == .limited)
            }
        }
    }
}

private struct CarScreenMiniPreview: View {
    @Environment(\.khsColors) private var colors
    let display: CarDisplay

    var body: some View {
        GeometryReader { geo in
            let innerWidth = max(120, geo.size.width - 28)
            let ratio = display.layout == .full ? 1.0 : CGFloat(display.panelPercent) / 100.0
            let videoW = display.layout == .full ? innerWidth : innerWidth * ratio
            let otherW = max(36, innerWidth - videoW)

            HStack(spacing: 8) {
                switch display.layout {
                case .full:
                    videoPane(width: innerWidth)
                case .left:
                    videoPane(width: videoW)
                    otherPane(width: otherW)
                case .right:
                    otherPane(width: otherW)
                    videoPane(width: videoW)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 92)
        .background(Color(hex: 0x161715), in: RoundedRectangle(cornerRadius: KhsRadius.md, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: KhsRadius.md, style: .continuous)
                .stroke(colors.border, lineWidth: 1)
        )
    }

    private func videoPane(width: CGFloat) -> some View {
        VStack(spacing: 2) {
            Text("VIDEO")
                .font(KhsFont.extraBold(12))
                .foregroundStyle(Color(hex: 0x161715))
            Text(display.layout == .full ? "100% · \(display.fit.label)" : "\(display.panelPercent)% · \(display.fit.label)")
                .font(KhsFont.labelSmall)
                .foregroundStyle(Color(hex: 0x161715).opacity(0.78))
        }
        .frame(width: width)
        .frame(maxHeight: .infinity)
        .background(colors.lime, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func otherPane(width: CGFloat) -> some View {
        Text(display.browserBeside ? "BROWSER" : "EMPTY")
            .font(KhsFont.labelSmall)
            .foregroundStyle(display.browserBeside ? colors.skyInk : Color.white.opacity(0.65))
            .frame(width: width)
            .frame(maxHeight: .infinity)
            .background(
                display.browserBeside ? colors.sky : Color(hex: 0x282B25),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
    }
}
