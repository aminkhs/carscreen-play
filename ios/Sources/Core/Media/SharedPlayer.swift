import AVFoundation
import Combine
import Foundation

public struct VideoEntry: Equatable, Codable, Identifiable, Sendable {
    public var id: String { uri }
    public let uri: String
    public let title: String
    public let bookmarkData: Data?
    public let isBundled: Bool

    public init(uri: String, title: String, bookmarkData: Data? = nil, isBundled: Bool = false) {
        self.uri = uri
        self.title = title
        self.bookmarkData = bookmarkData
        self.isBundled = isBundled
    }
}

public struct AudioTrackOption: Identifiable, Equatable, Sendable {
    public let id: Int
    public let title: String
    public let languageCode: String?
    public let isSelected: Bool
}

@MainActor
public final class SharedPlayer: ObservableObject {
    public static let shared = SharedPlayer()

    private static let playlistKey = "shared_player_playlist_v1"
    private static let resumeKey = "shared_player_resume_v1"

    public let player: AVPlayer = AVPlayer()

    @Published public private(set) var entries: [VideoEntry] = []
    @Published public private(set) var currentIndex: Int = 0
    @Published public private(set) var isPlaying: Bool = false
    @Published public private(set) var currentTime: Double = 0
    @Published public private(set) var duration: Double = 0
    @Published public private(set) var availableAudioTracks: [AudioTrackOption] = []
    @Published public private(set) var subtitleCues: [SubtitleCue] = []
    @Published public private(set) var subtitleLabel: String?
    @Published public private(set) var activeSubtitleText: String?
    @Published public private(set) var lastError: String?
    @Published public private(set) var currentItemToken: UUID = UUID()
    @Published public private(set) var isExternalPlaybackActive: Bool = false

    private let defaults: UserDefaults
    private var resumePositions: [String: Double] = [:]
    private var timeObserver: Any?
    private var statusObserver: NSKeyValueObservation?
    private var rateObserver: NSKeyValueObservation?
    private var externalPlaybackObserver: NSKeyValueObservation?
    private var displayCancellable: AnyCancellable?
    private var endObserver: NSObjectProtocol?
    private var activeSecurityURL: URL?
    private var lastSavedAt: Double = -10

    public var currentEntry: VideoEntry? {
        guard entries.indices.contains(currentIndex) else { return nil }
        return entries[currentIndex]
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        configureExternalPlayback()
        configureAudioSession()
        loadPersistedState()
        setupObservers()
    }

    deinit {
        if let timeObserver {
            player.removeTimeObserver(timeObserver)
        }
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        activeSecurityURL?.stopAccessingSecurityScopedResource()
    }

    private func configureExternalPlayback() {
        player.allowsExternalPlayback = true
        player.usesExternalPlaybackWhileExternalScreenIsActive = true
        player.externalPlaybackVideoGravity = SharedCarDisplayStore.shared.display.fit.videoGravity
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playback,
                mode: .moviePlayback,
                policy: .longFormVideo,
                options: []
            )
            try session.setActive(true)
        } catch {
            do {
                try session.setCategory(
                    .playback,
                    mode: .moviePlayback,
                    options: [.allowAirPlay, .allowBluetoothA2DP]
                )
                try session.setActive(true)
            } catch {
                // Best-effort on simulator/background transitions
            }
        }
    }

    private func loadPersistedState() {
        if let data = defaults.data(forKey: Self.playlistKey),
           let saved = try? JSONDecoder().decode([VideoEntry].self, from: data) {
            entries = saved
        }
        if let data = defaults.data(forKey: Self.resumeKey),
           let savedResume = try? JSONDecoder().decode([String: Double].self, from: data) {
            resumePositions = savedResume
        }
    }

    private func persistPlaylist() {
        if let data = try? JSONEncoder().encode(entries) {
            defaults.set(data, forKey: Self.playlistKey)
        }
    }

    private func persistResume() {
        if let data = try? JSONEncoder().encode(resumePositions) {
            defaults.set(data, forKey: Self.resumeKey)
        }
    }

    private func setupObservers() {
        let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor [weak self] in
                self?.handleTimeTick(time.seconds)
            }
        }

        rateObserver = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            let playing = player.timeControlStatus == .playing
            Task { @MainActor [weak self] in
                self?.isPlaying = playing
            }
        }

        externalPlaybackObserver = player.observe(\.isExternalPlaybackActive, options: [.initial, .new]) { [weak self] player, _ in
            let active = player.isExternalPlaybackActive
            Task { @MainActor [weak self] in
                self?.isExternalPlaybackActive = active
            }
        }

        displayCancellable = SharedCarDisplayStore.shared.$display
            .sink { [weak self] display in
                self?.player.externalPlaybackVideoGravity = display.fit.videoGravity
            }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: nil,
            queue: .main
        ) { [weak self] note in
            Task { @MainActor [weak self] in
                guard let self,
                      let item = note.object as? AVPlayerItem,
                      item === self.player.currentItem else { return }
                self.handlePlaybackEnded()
            }
        }
    }

    private func handleTimeTick(_ seconds: Double) {
        guard seconds.isFinite else { return }
        currentTime = max(0, seconds)

        if let itemDuration = player.currentItem?.duration.seconds, itemDuration.isFinite, itemDuration > 0 {
            duration = itemDuration
        } else {
            duration = 0
        }

        if !subtitleCues.isEmpty {
            activeSubtitleText = SubtitleParser.activeCue(at: currentTime, in: subtitleCues)?.text
        } else if activeSubtitleText != nil {
            activeSubtitleText = nil
        }

        if let uri = currentEntry?.uri, abs(currentTime - lastSavedAt) >= 2.0 {
            lastSavedAt = currentTime
            resumePositions[uri] = currentTime
            persistResume()
        }
    }

    private func handlePlaybackEnded() {
        if let uri = currentEntry?.uri {
            resumePositions[uri] = 0
            persistResume()
        }
        if currentIndex + 1 < entries.count {
            play(at: currentIndex + 1, startTime: 0)
        } else {
            isPlaying = false
        }
    }

    public func playBundledTestVideo() {
        guard let url = Bundle.main.url(forResource: "test-pattern", withExtension: "mp4", subdirectory: "Media")
            ?? Bundle.main.url(forResource: "test-pattern", withExtension: "mp4") else {
            lastError = "Bundled test-pattern.mp4 not found"
            return
        }
        let entry = VideoEntry(uri: url.absoluteString, title: "Test Pattern (CC0)", isBundled: true)
        if !entries.contains(where: { $0.uri == entry.uri }) {
            entries.insert(entry, at: 0)
            persistPlaylist()
        }
        if let idx = entries.firstIndex(where: { $0.uri == entry.uri }) {
            play(at: idx, startTime: 0)
        }
        if let srtUrl = Bundle.main.url(forResource: "test-subtitles-fa", withExtension: "srt", subdirectory: "Media")
            ?? Bundle.main.url(forResource: "test-subtitles-fa", withExtension: "srt"),
           let data = try? Data(contentsOf: srtUrl) {
            try? loadSubtitles(data: data, filename: "test-subtitles-fa.srt", encodingName: "UTF-8")
        }
    }

    public func openURL(_ raw: String, title: String? = nil) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard BrowserUrlPolicy.isWebUrl(trimmed), let url = URL(string: trimmed) else {
            lastError = "Enter a valid http:// or https:// stream URL"
            return
        }
        let resolvedTitle = (title?.isEmpty == false)
            ? title!
            : (url.lastPathComponent.isEmpty ? (url.host ?? "Network stream") : url.lastPathComponent)
        let entry = VideoEntry(uri: url.absoluteString, title: resolvedTitle)
        if let existing = entries.firstIndex(where: { $0.uri == entry.uri }) {
            play(at: existing)
        } else {
            entries.insert(entry, at: 0)
            persistPlaylist()
            play(at: 0)
        }
    }

    public func addLocalFile(url: URL, title: String? = nil) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }
        let bookmark = try? url.bookmarkData(
            options: [],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        let resolvedTitle = (title?.isEmpty == false) ? title! : url.lastPathComponent
        let entry = VideoEntry(uri: url.absoluteString, title: resolvedTitle, bookmarkData: bookmark)
        if let existing = entries.firstIndex(where: { $0.uri == entry.uri }) {
            entries[existing] = entry
            persistPlaylist()
            play(at: existing)
        } else {
            entries.insert(entry, at: 0)
            persistPlaylist()
            play(at: 0)
        }
    }

    public func importPlaylist(_ parsed: [PlaylistEntry]) {
        guard !parsed.isEmpty else { return }
        let mapped = parsed.map { VideoEntry(uri: $0.uri, title: $0.title) }
        entries = mapped
        persistPlaylist()
        play(at: 0, startTime: 0)
    }

    public func play(entries newEntries: [VideoEntry], index: Int = 0, startTime: Double? = nil) {
        guard !newEntries.isEmpty else { return }
        entries = newEntries
        persistPlaylist()
        play(at: max(0, min(index, newEntries.count - 1)), startTime: startTime)
    }

    public func play(at index: Int, startTime: Double? = nil) {
        guard entries.indices.contains(index) else { return }
        currentIndex = index
        lastError = nil

        let entry = entries[index]
        guard let url = resolvePlayableURL(for: entry) else {
            lastError = "Video file is no longer accessible"
            return
        }

        configureAudioSession()
        let item = AVPlayerItem(url: url)
        let ceiling = AppSettingsStore.shared.settings.qualityCeiling.maxBitrate
        if ceiling > 0 {
            item.preferredPeakBitRate = ceiling
        }

        statusObserver?.invalidate()
        statusObserver = item.observe(\.status, options: [.new]) { [weak self] item, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if item.status == .failed {
                    self.lastError = item.error?.localizedDescription ?? "Playback failed"
                } else if item.status == .readyToPlay {
                    await self.refreshAudioTracks(for: item)
                }
            }
        }

        player.replaceCurrentItem(with: item)
        currentItemToken = UUID()

        let resume = startTime ?? resumePositions[entry.uri] ?? 0
        if resume > 1.0 {
            let target = CMTime(seconds: resume, preferredTimescale: 600)
            player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero)
        } else {
            currentTime = 0
        }
        player.play()
    }

    private func resolvePlayableURL(for entry: VideoEntry) -> URL? {
        activeSecurityURL?.stopAccessingSecurityScopedResource()
        activeSecurityURL = nil

        if entry.isBundled,
           let bundleURL = Bundle.main.url(forResource: "test-pattern", withExtension: "mp4", subdirectory: "Media")
            ?? Bundle.main.url(forResource: "test-pattern", withExtension: "mp4") {
            return bundleURL
        }

        if let bookmark = entry.bookmarkData {
            var stale = false
            if let resolved = try? URL(
                resolvingBookmarkData: bookmark,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &stale
            ) {
                if resolved.startAccessingSecurityScopedResource() {
                    activeSecurityURL = resolved
                }
                return resolved
            }
        }

        if let url = URL(string: entry.uri) {
            if url.isFileURL, url.startAccessingSecurityScopedResource() {
                activeSecurityURL = url
            }
            return url
        }
        return nil
    }

    public func togglePlayPause() {
        if player.timeControlStatus == .playing {
            player.pause()
        } else {
            if player.currentItem == nil {
                if !entries.isEmpty {
                    play(at: currentIndex)
                } else {
                    playBundledTestVideo()
                }
                return
            }
            if duration > 0, currentTime >= duration - 0.5 {
                player.seek(to: .zero)
            }
            configureAudioSession()
            player.play()
        }
    }

    public func pause() {
        player.pause()
    }

    public func seek(by seconds: Double) {
        let target = max(0, currentTime + seconds)
        let clamped = duration > 0 ? min(duration, target) : target
        let cm = CMTime(seconds: clamped, preferredTimescale: 600)
        player.seek(to: cm, toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = clamped
    }

    public func seek(to seconds: Double) {
        let clamped = max(0, duration > 0 ? min(duration, seconds) : seconds)
        player.seek(to: CMTime(seconds: clamped, preferredTimescale: 600))
        currentTime = clamped
    }

    public func nextTrack() {
        guard !entries.isEmpty else { return }
        let next = (currentIndex + 1) % entries.count
        play(at: next, startTime: 0)
    }

    public func previousTrack() {
        guard !entries.isEmpty else { return }
        if currentTime > 4.0 {
            seek(to: 0)
            return
        }
        let prev = (currentIndex - 1 + entries.count) % entries.count
        play(at: prev, startTime: 0)
    }

    public func removeEntry(at index: Int) {
        guard entries.indices.contains(index) else { return }
        let removedCurrent = (index == currentIndex)
        entries.remove(at: index)
        persistPlaylist()
        if entries.isEmpty {
            player.replaceCurrentItem(with: nil)
            currentIndex = 0
            currentTime = 0
            duration = 0
            currentItemToken = UUID()
        } else if removedCurrent {
            let next = min(index, entries.count - 1)
            play(at: next)
        } else if index < currentIndex {
            currentIndex -= 1
        }
    }

    public func clearPlaylist() {
        player.replaceCurrentItem(with: nil)
        entries.removeAll()
        persistPlaylist()
        currentIndex = 0
        currentTime = 0
        duration = 0
        currentItemToken = UUID()
    }

    public func loadSubtitles(data: Data, filename: String?, encodingName: String) throws {
        let cues = try SubtitleParser.parse(data: data, filename: filename, encodingName: encodingName)
        subtitleCues = cues
        subtitleLabel = filename ?? "External subtitle"
        activeSubtitleText = SubtitleParser.activeCue(at: currentTime, in: cues)?.text
    }

    public func clearSubtitles() {
        subtitleCues = []
        subtitleLabel = nil
        activeSubtitleText = nil
    }

    public func selectAudioTrack(id: Int) {
        guard let item = player.currentItem else { return }
        Task {
            guard let group = try? await item.asset.loadMediaSelectionGroup(for: .audible) else { return }
            let options = group.options
            if options.indices.contains(id) {
                item.select(options[id], in: group)
                await refreshAudioTracks(for: item)
            }
        }
    }

    private func refreshAudioTracks(for item: AVPlayerItem) async {
        guard let group = try? await item.asset.loadMediaSelectionGroup(for: .audible) else {
            availableAudioTracks = []
            return
        }
        let selected = item.currentMediaSelection.selectedMediaOption(in: group)
        availableAudioTracks = group.options.enumerated().map { idx, opt in
            AudioTrackOption(
                id: idx,
                title: opt.displayName,
                languageCode: opt.extendedLanguageTag,
                isSelected: opt == selected
            )
        }
    }
}
