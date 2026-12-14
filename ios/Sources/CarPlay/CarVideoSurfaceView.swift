import AVFoundation
import SwiftUI
import UIKit

/// External display / CPWindow-ready video + split browser surface respecting CarDisplay layout & Driving Lock.
public struct CarVideoSurfaceView: View {
    @ObservedObject private var displayStore = SharedCarDisplayStore.shared
    @ObservedObject private var playerStore = SharedPlayer.shared
    @ObservedObject private var speedGuard = CoreLocationSpeedGuard.shared

    private let colors: KhsColorTokens = .dark

    public init() {}

    private var isLocked: Bool {
        let enforced = BuildConfig.drivingLockEnforced || displayStore.display.safetyLock
        return enforced && speedGuard.state.isLocked
    }

    public var body: some View {
        ZStack {
            Color(hex: 0x161715).ignoresSafeArea()

            if isLocked {
                drivingLockOverlay
            } else {
                contentLayout
            }
        }
        .environment(\.khsColors, colors)
    }

    @ViewBuilder
    private var contentLayout: some View {
        let d = displayStore.display
        GeometryReader { geo in
            let ratio = CGFloat(d.panelPercent) / 100.0
            switch d.layout {
            case .full:
                videoPane
                    .frame(width: geo.size.width, height: geo.size.height)
            case .left:
                HStack(spacing: 0) {
                    videoPane
                        .frame(width: geo.size.width * ratio, height: geo.size.height)
                    sidePane(beside: d.browserBeside)
                        .frame(width: geo.size.width * (1.0 - ratio), height: geo.size.height)
                }
            case .right:
                HStack(spacing: 0) {
                    sidePane(beside: d.browserBeside)
                        .frame(width: geo.size.width * (1.0 - ratio), height: geo.size.height)
                    videoPane
                        .frame(width: geo.size.width * ratio, height: geo.size.height)
                }
            }
        }
    }

    private var videoPane: some View {
        ZStack(alignment: .bottom) {
            PlayerLayerRepresentable(
                player: playerStore.player,
                videoGravity: displayStore.display.fit.videoGravity
            )
            .background(Color.black)

            if let subtitle = playerStore.activeSubtitleText, !subtitle.isEmpty {
                Text(subtitle)
                    .font(KhsFont.semiBold(AppSettingsStore.shared.settings.subtitleFontSize))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color.black.opacity(0.72), in: RoundedRectangle(cornerRadius: 12))
                    .padding(.bottom, 20)
            }
        }
    }

    @ViewBuilder
    private func sidePane(beside: Bool) -> some View {
        if beside {
            ExternalWebPaneView(urlString: BrowserUrlPolicy.youtube)
        } else {
            VStack(spacing: 12) {
                KhsBadge("CAR SCREEN STANDBY", containerColor: colors.lime, contentColor: colors.limeInk)
                Text(playerStore.currentEntry?.title ?? "No video selected")
                    .font(KhsFont.titleMedium)
                    .foregroundStyle(colors.ink)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(hex: 0x1C1E1A))
        }
    }

    private var drivingLockOverlay: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(colors.lime)
                    .frame(width: 96, height: 96)
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(colors.limeInk)
            }
            Text("AUDIO ONLY · DRIVING LOCK")
                .font(KhsFont.titleLarge)
                .foregroundStyle(colors.lime)
            Text("Video hidden above 30 km/h while sound continues uninterrupted.")
                .font(KhsFont.bodyMedium)
                .foregroundStyle(colors.muted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
    }
}

public struct PlayerLayerRepresentable: UIViewRepresentable {
    public let player: AVPlayer
    public let videoGravity: AVLayerVideoGravity

    public init(player: AVPlayer, videoGravity: AVLayerVideoGravity) {
        self.player = player
        self.videoGravity = videoGravity
    }

    public func makeUIView(context: Context) -> PlayerLayerUIView {
        let view = PlayerLayerUIView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = videoGravity
        return view
    }

    public func updateUIView(_ uiView: PlayerLayerUIView, context: Context) {
        if uiView.playerLayer.player !== player {
            uiView.playerLayer.player = player
        }
        if uiView.playerLayer.videoGravity != videoGravity {
            uiView.playerLayer.videoGravity = videoGravity
        }
    }
}

public final class PlayerLayerUIView: UIView {
    public override static var layerClass: AnyClass { AVPlayerLayer.self }
    public var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

private struct ExternalWebPaneView: View {
    let urlString: String
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "globe")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(Color(hex: 0xB9DDF5))
            Text("Side Browser Pane")
                .font(KhsFont.titleSmall)
                .foregroundStyle(.white)
            Text(urlString)
                .font(KhsFont.bodySmall)
                .foregroundStyle(Color(hex: 0xBAC0B5))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(hex: 0x162C3D))
    }
}
