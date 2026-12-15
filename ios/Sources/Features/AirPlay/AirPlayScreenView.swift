import AVKit
import SwiftUI

public struct AirPlayScreenView: View {
    @Environment(\.khsColors) private var colors
    @ObservedObject private var displayStore = SharedCarDisplayStore.shared
    @ObservedObject private var playerStore = SharedPlayer.shared
    @ObservedObject private var displayMonitor = ExternalDisplayMonitor.shared

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("AirPlay & Screen")
                        .font(KhsFont.headlineMedium)
                        .foregroundStyle(colors.ink)
                    Text("Stream SharedPlayer video to AirPlay receivers, CarPlay Video, or wired/wireless external displays.")
                        .font(KhsFont.bodyMedium)
                        .foregroundStyle(colors.muted)
                }

                    KhsCard(tone: displayMonitor.hasExternalDisplay || playerStore.isExternalPlaybackActive ? .success : .sky) {
                    HStack {
                        KhsBadge(
                            playerStore.isExternalPlaybackActive
                                ? "AIRPLAY VIDEO ACTIVE"
                                : (displayMonitor.hasExternalDisplay ? "EXTERNAL DISPLAY ACTIVE" : "READY TO ROUTE"),
                            containerColor: displayMonitor.hasExternalDisplay || playerStore.isExternalPlaybackActive ? colors.success : colors.skyInk,
                            contentColor: .white
                        )
                        Spacer()
                        AirPlayRoutePickerRepresentable(tintColor: UIColor(hex: 0x161715))
                            .frame(width: 40, height: 40)
                            .background(colors.lime, in: Circle())
                    }

                    Text(
                        playerStore.isExternalPlaybackActive
                            ? "Streaming video via AirPlay external playback"
                            : (displayMonitor.hasExternalDisplay ? "\(max(1, displayMonitor.externalDisplayCount)) external display connected" : "Tap the AirPlay icon to choose a display")
                    )
                        .font(KhsFont.titleLarge)

                    Text("Active track: \(playerStore.currentEntry?.title ?? "None selected") · \(playerStore.isPlaying ? "Playing" : "Paused")")
                        .font(KhsFont.bodySmall)
                }

                KhsCard(tone: .neutral) {
                    Text("Live External Display Facts")
                        .font(KhsFont.titleMedium)

                    factRow("Connected Screens", "\(displayMonitor.connectedScreenCount)")
                    factRow("External AirPlay Video", playerStore.isExternalPlaybackActive ? "Active" : "Standby")
                    factRow("CarPlay Template Scene", CarPlayConnectionState.shared.isConnected ? "Connected" : "Standby")
                    factRow("CarPlay Video (iOS 26.4+)", CarPlayConnectionState.shared.supportsVideoPlayback ? "Supported" : "Not reported")
                    factRow("AirPlay Policy", "AVAudioSession .longFormVideo + externalPlayback")
                    factRow("Car Surface Layout", "\(displayStore.display.layout.label) (\(displayStore.display.fit.label))")

                    KhsOutlineButton("Refresh screen detection", systemImage: "arrow.clockwise") {
                        displayMonitor.refresh()
                    }
                }

                InfoCard(
                    title: "About iOS Screen Output",
                    body: "iOS apps cannot capture other apps in the background without ReplayKit Broadcast. Instead, CarScreen Play shares one AVPlayer instance directly across AirPlay Video, external UIWindowScene displays, Picture-in-Picture, and the CarPlay Now Playing side card.",
                    tone: .alt,
                    badge: "EVIDENCE FIRST"
                )
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .onAppear {
            displayMonitor.refresh()
        }
    }

    private func factRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(KhsFont.bodySmall)
                .foregroundStyle(colors.muted)
            Spacer()
            Text(value)
                .font(KhsFont.labelMedium)
                .foregroundStyle(colors.ink)
        }
        .padding(.vertical, 2)
    }
}

public struct AirPlayRoutePickerRepresentable: UIViewRepresentable {
    public let tintColor: UIColor

    public init(tintColor: UIColor = .label) {
        self.tintColor = tintColor
    }

    public func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.tintColor = tintColor
        picker.activeTintColor = UIColor(hex: 0x216B43)
        picker.prioritizesVideoDevices = true
        return picker
    }

    public func updateUIView(_ uiView: AVRoutePickerView, context: Context) {
        uiView.tintColor = tintColor
    }
}
