import AVFoundation
import AVKit
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

public struct PlaybackView: View {
    @Environment(\.khsColors) private var colors
    @Binding public var isFullscreen: Bool

    @ObservedObject private var playerStore = SharedPlayer.shared
    @ObservedObject private var displayStore = SharedCarDisplayStore.shared
    @ObservedObject private var settingsStore = AppSettingsStore.shared

    @StateObject private var pipHolder = PiPControllerHolder()

    @State private var urlInput: String = ""
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var importerMode: ImporterMode?
    @State private var statusMessage: String?

    private enum ImporterMode: Identifiable {
        case video, playlist, subtitle
        var id: Self { self }

        var contentTypes: [UTType] {
            switch self {
            case .video:
                return [.movie, .mpeg4Movie, .quickTimeMovie, .video, .audiovisualContent]
            case .playlist:
                let m3u = UTType(filenameExtension: "m3u") ?? .plainText
                let m3u8 = UTType(filenameExtension: "m3u8") ?? .plainText
                return [m3u, m3u8, .plainText]
            case .subtitle:
                let srt = UTType(filenameExtension: "srt") ?? .plainText
                let vtt = UTType(filenameExtension: "vtt") ?? .plainText
                return [srt, vtt, .plainText]
            }
        }
    }

    public init(isFullscreen: Binding<Bool>) {
        _isFullscreen = isFullscreen
    }

    public var body: some View {
        Group {
            if isFullscreen {
                fullscreenPlayer
            } else {
                standardView
            }
        }
        .fileImporter(
            isPresented: Binding(
                get: { importerMode != nil },
                set: { if !$0 { importerMode = nil } }
            ),
            allowedContentTypes: importerMode?.contentTypes ?? [.data],
            allowsMultipleSelection: false
        ) { result in
            guard let mode = importerMode else { return }
            importerMode = nil
            handleImportedFile(result, mode: mode)
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let newItem else { return }
            Task { await importPhotoVideo(newItem) }
        }
        .onAppear {
            if urlInput.isEmpty {
                urlInput = settingsStore.settings.testStreamURL
            }
        }
    }

    private var standardView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Watch Videos")
                        .font(KhsFont.headlineMedium)
                        .foregroundStyle(colors.ink)
                    Spacer()
                    if let entry = playerStore.currentEntry {
                        KhsBadge(
                            playerStore.isPlaying ? "PLAYING" : "PAUSED",
                            containerColor: playerStore.isPlaying ? colors.lime : colors.surfaceAlt,
                            contentColor: playerStore.isPlaying ? colors.limeInk : colors.ink
                        )
                        .accessibilityLabel(entry.title)
                    }
                }

                playerContainer(height: 220, cornerRadius: KhsRadius.card)

                controlStrip

                if let err = playerStore.lastError ?? statusMessage {
                    KhsStatusBanner(err, tone: playerStore.lastError != nil ? .error : .sky)
                }

                sourcesCard
                subtitlesCard
                playlistCard
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
    }

    private var fullscreenPlayer: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            playerContainer(height: nil, cornerRadius: 0)
                .ignoresSafeArea()

            HStack(spacing: 10) {
                Button {
                    playerStore.seek(by: 15)
                } label: {
                    Text("+15s ⏩")
                        .font(KhsFont.labelLarge)
                        .foregroundStyle(colors.limeInk)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(colors.lime, in: Capsule())
                }
                .buttonStyle(.plain)

                Button {
                    isFullscreen = false
                } label: {
                    Text("Exit fullscreen")
                        .font(KhsFont.labelMedium)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.72), in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(20)
        }
    }

    private func playerContainer(height: CGFloat?, cornerRadius: CGFloat) -> some View {
        ZStack {
            PiPPlayerLayerRepresentable(
                player: playerStore.player,
                videoGravity: displayStore.display.fit.videoGravity,
                pipHolder: pipHolder
            )
            .background(Color.black)

            if playerStore.currentEntry == nil {
                VStack(spacing: 10) {
                    Image(systemName: "play.rectangle.fill")
                        .font(.system(size: 38))
                        .foregroundStyle(colors.lime)
                    Text("No video loaded")
                        .font(KhsFont.titleMedium)
                        .foregroundStyle(.white)
                    Button {
                        playerStore.playBundledTestVideo()
                    } label: {
                        Text("Play Test Pattern")
                            .font(KhsFont.labelMedium)
                            .foregroundStyle(colors.limeInk)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(colors.lime, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            // AirPlay button & time badge
            VStack {
                HStack {
                    if playerStore.duration > 0 || playerStore.currentTime > 0 {
                        Text("\(formatTime(playerStore.currentTime)) / \(formatTime(playerStore.duration))")
                            .font(KhsFont.labelSmall)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.black.opacity(0.65), in: Capsule())
                    }
                    Spacer()
                    AirPlayRoutePickerRepresentable(tintColor: .white)
                        .frame(width: 36, height: 36)
                        .background(Color.black.opacity(0.6), in: Circle())
                }
                .padding(12)

                Spacer()

                if let sub = playerStore.activeSubtitleText, !sub.isEmpty {
                    Text(sub)
                        .font(KhsFont.semiBold(settingsStore.settings.subtitleFontSize))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .environment(\.layoutDirection, settingsStore.settings.subtitleLanguage == "fa" || settingsStore.settings.subtitleLanguage == "ar" ? .rightToLeft : .leftToRight)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .padding(.horizontal, 16)
                        .padding(.bottom, 14)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            if cornerRadius > 0 {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(colors.border, lineWidth: 1)
            }
        }
    }

    private var controlStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                pillButton(
                    playerStore.isPlaying ? "Pause" : "Play",
                    icon: playerStore.isPlaying ? "pause.fill" : "play.fill",
                    isDark: true
                ) {
                    playerStore.togglePlayPause()
                }

                Button {
                    playerStore.seek(by: 15)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "goforward.15")
                            .font(.system(size: 14, weight: .bold))
                        Text("+15s")
                            .font(KhsFont.labelLarge)
                    }
                    .foregroundStyle(colors.limeInk)
                    .padding(.horizontal, 16)
                    .frame(height: 42)
                    .background(colors.lime, in: Capsule())
                }
                .buttonStyle(.plain)

                pillButton("Fullscreen", icon: "arrow.up.left.and.arrow.down.right") {
                    isFullscreen = true
                }

                pillButton("Mode: \(displayStore.display.fit.label)", icon: "aspectratio") {
                    displayStore.update { $0.fit = CarFit.allCases.after($0.fit) }
                }

                if pipHolder.isPiPPossible {
                    pillButton("PiP", icon: "pip.enter") {
                        pipHolder.togglePiP()
                    }
                }

                Menu {
                    if playerStore.availableAudioTracks.isEmpty {
                        Text("Single or default audio track")
                    } else {
                        ForEach(playerStore.availableAudioTracks) { track in
                            Button {
                                playerStore.selectAudioTrack(id: track.id)
                            } label: {
                                Label(track.title, systemImage: track.isSelected ? "checkmark" : "speaker.wave.2")
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "speaker.wave.2")
                            .font(.system(size: 13, weight: .semibold))
                        Text("Audio")
                            .font(KhsFont.labelMedium)
                    }
                    .foregroundStyle(colors.ink)
                    .padding(.horizontal, 14)
                    .frame(height: 42)
                    .background(colors.surface, in: Capsule())
                    .overlay(Capsule().stroke(colors.border, lineWidth: 1))
                }
            }
        }
    }

    private var sourcesCard: some View {
        KhsCard(tone: .neutral) {
            Text("Open Video or Stream")
                .font(KhsFont.titleMedium)

            HStack(spacing: 10) {
                KhsDarkButton("Files", systemImage: "folder.fill") {
                    importerMode = .video
                }

                PhotosPicker(selection: $selectedPhotoItem, matching: .videos) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Photos")
                            .font(KhsFont.labelLarge)
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(colors.ink)
                    .background(colors.surface, in: Capsule())
                    .overlay(Capsule().stroke(colors.border, lineWidth: 1))
                }
            }

            HStack(spacing: 8) {
                KhsTextField(
                    "",
                    text: $urlInput,
                    placeholder: "https://.../video.mp4 or .m3u8",
                    keyboardType: .URL,
                    submitLabel: .go
                ) {
                    openStreamFromInput()
                }
                Button {
                    openStreamFromInput()
                } label: {
                    Text("Play")
                        .font(KhsFont.labelLarge)
                        .foregroundStyle(colors.limeInk)
                        .padding(.horizontal, 18)
                        .frame(height: 48)
                        .background(colors.lime, in: Capsule())
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 10) {
                KhsOutlineButton("Test video", systemImage: "tv") {
                    playerStore.playBundledTestVideo()
                    statusMessage = "Loaded bundled test-pattern.mp4 + Persian SRT"
                }
                KhsOutlineButton("Import .m3u", systemImage: "list.bullet") {
                    importerMode = .playlist
                }
            }
        }
    }

    private var subtitlesCard: some View {
        KhsCard(tone: .mint) {
            HStack {
                Text("Subtitles (.srt / .vtt)")
                    .font(KhsFont.titleMedium)
                Spacer()
                KhsBadge(
                    settingsStore.settings.subtitleEncoding,
                    containerColor: colors.mintInk,
                    contentColor: .white
                )
            }

            Text(
                playerStore.subtitleLabel != nil
                    ? "Loaded: \(playerStore.subtitleLabel!) (\(playerStore.subtitleCues.count) cues)"
                    : "Supports UTF-8 & Windows-1256 Persian subtitles synced with AVPlayer."
            )
            .font(KhsFont.bodySmall)

            HStack(spacing: 10) {
                KhsDarkButton("Load SRT / VTT", systemImage: "captions.bubble.fill") {
                    importerMode = .subtitle
                }
                if playerStore.subtitleLabel != nil {
                    KhsOutlineButton("Clear", borderColor: colors.mintInk, contentColor: colors.mintInk) {
                        playerStore.clearSubtitles()
                    }
                }
            }
        }
    }

    private var playlistCard: some View {
        KhsCard(tone: .neutral) {
            HStack {
                Text("Playlist (\(playerStore.entries.count))")
                    .font(KhsFont.titleMedium)
                Spacer()
                if !playerStore.entries.isEmpty {
                    Button("Clear") {
                        playerStore.clearPlaylist()
                    }
                    .font(KhsFont.labelMedium)
                    .foregroundStyle(colors.error)
                }
            }

            if playerStore.entries.isEmpty {
                Text("Open a local video, Photos video, HLS stream, or .m3u playlist. Items sync automatically to CarPlay.")
                    .font(KhsFont.bodySmall)
                    .foregroundStyle(colors.muted)
            } else {
                ForEach(Array(playerStore.entries.enumerated()), id: \.element.id) { idx, entry in
                    let active = idx == playerStore.currentIndex
                    Button {
                        playerStore.play(at: idx)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: active ? (playerStore.isPlaying ? "speaker.wave.2.fill" : "pause.fill") : "play.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(active ? colors.limeInk : colors.ink)
                                .frame(width: 34, height: 34)
                                .background(active ? colors.lime : colors.surfaceAlt, in: Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.title)
                                    .font(KhsFont.titleSmall)
                                    .foregroundStyle(colors.ink)
                                    .lineLimit(1)
                                Text(active ? (playerStore.isPlaying ? "Playing now" : "Paused") : entry.uri)
                                    .font(KhsFont.bodySmall)
                                    .foregroundStyle(colors.muted)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if active {
                                KhsBadge(
                                    playerStore.isPlaying ? "LIVE" : "ACTIVE",
                                    containerColor: colors.lime,
                                    contentColor: colors.limeInk
                                )
                            }
                        }
                        .padding(10)
                        .background(
                            active ? colors.lime.opacity(0.18) : colors.surfaceAlt.opacity(0.45),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func pillButton(_ title: String, icon: String, isDark: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                Text(title)
                    .font(KhsFont.labelMedium)
            }
            .foregroundStyle(isDark ? .white : colors.ink)
            .padding(.horizontal, 14)
            .frame(height: 42)
            .background(isDark ? Color(hex: 0x161715) : colors.surface, in: Capsule())
            .overlay {
                if !isDark {
                    Capsule().stroke(colors.border, lineWidth: 1)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func openStreamFromInput() {
        let trimmed = urlInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        playerStore.openURL(trimmed)
        statusMessage = "Opening stream URL..."
    }

    private func handleImportedFile(_ result: Result<[URL], Error>, mode: ImporterMode) {
        switch result {
        case .failure(let error):
            statusMessage = error.localizedDescription
        case .success(let urls):
            guard let url = urls.first else { return }
            switch mode {
            case .video:
                playerStore.addLocalFile(url: url, title: url.lastPathComponent)
                statusMessage = "Added \(url.lastPathComponent)"
            case .playlist:
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                do {
                    let text = try String(contentsOf: url, encoding: .utf8)
                    let entries = try PlaylistParser.parse(text)
                    if entries.isEmpty {
                        statusMessage = "No supported HTTP/HTTPS entries found in playlist"
                    } else {
                        playerStore.importPlaylist(entries)
                        statusMessage = "Imported \(entries.count) playlist entries"
                    }
                } catch {
                    statusMessage = error.localizedDescription
                }
            case .subtitle:
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                do {
                    let data = try Data(contentsOf: url)
                    try playerStore.loadSubtitles(
                        data: data,
                        filename: url.lastPathComponent,
                        encodingName: settingsStore.settings.subtitleEncoding
                    )
                    statusMessage = "Loaded subtitle \(url.lastPathComponent)"
                } catch {
                    statusMessage = error.localizedDescription
                }
            }
        }
    }

    private func importPhotoVideo(_ item: PhotosPickerItem) async {
        do {
            guard let movie = try await item.loadTransferable(type: PickedMovieFile.self) else {
                statusMessage = "Could not load selected video from Photos"
                return
            }
            playerStore.addLocalFile(url: movie.url, title: movie.url.lastPathComponent)
            statusMessage = "Added \(movie.url.lastPathComponent)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "00:00" }
        let total = Int(seconds)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }
}

private struct PickedMovieFile: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("PickedVideos", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let dest = dir.appendingPathComponent(received.file.lastPathComponent)
            if FileManager.default.fileExists(atPath: dest.path) {
                try? FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.copyItem(at: received.file, to: dest)
            return PickedMovieFile(url: dest)
        }
    }
}

@MainActor
private final class PiPControllerHolder: NSObject, ObservableObject, AVPictureInPictureControllerDelegate {
    @Published var isPiPPossible: Bool = false
    private var controller: AVPictureInPictureController?

    func attach(to layer: AVPlayerLayer) {
        guard AVPictureInPictureController.isPictureInPictureSupported() else {
            isPiPPossible = false
            return
        }
        if controller?.playerLayer === layer { return }
        let pip = AVPictureInPictureController(playerLayer: layer)
        pip?.delegate = self
        controller = pip
        isPiPPossible = pip != nil
    }

    func togglePiP() {
        guard let controller else { return }
        if controller.isPictureInPictureActive {
            controller.stopPictureInPicture()
        } else {
            controller.startPictureInPicture()
        }
    }
}

private struct PiPPlayerLayerRepresentable: UIViewRepresentable {
    let player: AVPlayer
    let videoGravity: AVLayerVideoGravity
    let pipHolder: PiPControllerHolder

    func makeUIView(context: Context) -> PlayerLayerUIView {
        let view = PlayerLayerUIView()
        view.playerLayer.player = player
        view.playerLayer.videoGravity = videoGravity
        Task { @MainActor in
            pipHolder.attach(to: view.playerLayer)
        }
        return view
    }

    func updateUIView(_ uiView: PlayerLayerUIView, context: Context) {
        if uiView.playerLayer.player !== player {
            uiView.playerLayer.player = player
        }
        if uiView.playerLayer.videoGravity != videoGravity {
            uiView.playerLayer.videoGravity = videoGravity
        }
        Task { @MainActor in
            pipHolder.attach(to: uiView.playerLayer)
        }
    }
}
