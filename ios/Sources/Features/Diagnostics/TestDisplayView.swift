import QuartzCore
import SwiftUI

public struct TestDisplayView: View {
    @Environment(\.khsColors) private var colors
    @StateObject private var fpsMeter = DisplayFPSMeter()

    public let onOpenVideos: () -> Void

    public init(onOpenVideos: @escaping () -> Void) {
        self.onOpenVideos = onOpenVideos
    }

    private let barColors: [Color] = [
        Color(hex: 0xFFFFFF),
        Color(hex: 0xD4FA56),
        Color(hex: 0x00E5FF),
        Color(hex: 0xC9EDCF),
        Color(hex: 0xDED3F7),
        Color(hex: 0xB42318),
        Color(hex: 0x2A5AC8)
    ]

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Test Display")
                    .font(KhsFont.headlineMedium)
                    .foregroundStyle(colors.ink)

                ZStack(alignment: .topTrailing) {
                    HStack(spacing: 0) {
                        ForEach(Array(barColors.enumerated()), id: \.offset) { _, color in
                            color
                        }
                    }
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: KhsRadius.card, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: KhsRadius.card, style: .continuous)
                            .stroke(colors.border, lineWidth: 1)
                    )

                    KhsBadge(
                        String(format: "%.1f FPS", fpsMeter.fps),
                        containerColor: Color(hex: 0x161715),
                        contentColor: colors.lime
                    )
                    .padding(14)
                }

                KhsCard(tone: .dark) {
                    HStack {
                        KhsBadge("CADISPLAYLINK", containerColor: colors.lime, contentColor: colors.limeInk)
                        Spacer()
                        Text("\(ExternalDisplayMonitor.shared.primaryMaxFramesPerSecond) Hz max")
                            .font(KhsFont.labelMedium)
                            .foregroundStyle(colors.darkCardMuted)
                    }
                    Text("Live Phone Frame Rate: \(Int(fpsMeter.fps.rounded())) fps")
                        .font(KhsFont.titleLarge)
                    Text("Verifies smooth UI rendering before testing test-pattern.mp4 or CarPlay Now Playing side card.")
                        .font(KhsFont.bodySmall)
                        .foregroundStyle(colors.darkCardMuted)
                    KhsPrimaryButton("Play Bundled Test Video", systemImage: "play.fill") {
                        SharedPlayer.shared.playBundledTestVideo()
                        onOpenVideos()
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .onAppear { fpsMeter.start() }
        .onDisappear { fpsMeter.stop() }
    }
}

@MainActor
private final class DisplayFPSMeter: ObservableObject {
    @Published var fps: Double = 60
    private var link: CADisplayLink?
    private var frameCount: Int = 0
    private var lastTimestamp: CFTimeInterval = 0

    func start() {
        guard link == nil else { return }
        let dl = CADisplayLink(target: self, selector: #selector(step(_:)))
        dl.add(to: .main, forMode: .common)
        link = dl
    }

    func stop() {
        link?.invalidate()
        link = nil
        frameCount = 0
        lastTimestamp = 0
    }

    @objc private func step(_ sender: CADisplayLink) {
        if lastTimestamp == 0 {
            lastTimestamp = sender.timestamp
            return
        }
        frameCount += 1
        let elapsed = sender.timestamp - lastTimestamp
        if elapsed >= 0.5 {
            fps = Double(frameCount) / elapsed
            frameCount = 0
            lastTimestamp = sender.timestamp
        }
    }
}
