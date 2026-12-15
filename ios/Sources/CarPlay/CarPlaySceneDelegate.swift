import CarPlay
import Combine
import CoreMedia
import UIKit

@MainActor
public final class CarPlayConnectionState: ObservableObject {
    public static let shared = CarPlayConnectionState()
    @Published public var isConnected: Bool = false
    @Published public var supportsVideoPlayback: Bool = false
    private init() {}
}

@MainActor
public final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate, CPSessionConfigurationDelegate {
    private var interfaceController: CPInterfaceController?
    private var sessionConfiguration: CPSessionConfiguration?
    private var cancellables = Set<AnyCancellable>()

    private var watchListTemplate: CPListTemplate?
    private var displayListTemplate: CPListTemplate?

    private let playerStore = SharedPlayer.shared
    private let displayStore = SharedCarDisplayStore.shared
    private let speedGuard = CoreLocationSpeedGuard.shared
    private let liveCover = LiveCoverEngine.shared

    public override init() {
        super.init()
    }

    nonisolated public func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        Task { @MainActor in
            self.interfaceController = interfaceController
            let sessionConfig = CPSessionConfiguration(delegate: self)
            self.sessionConfiguration = sessionConfig
            CarPlayConnectionState.shared.isConnected = true
            if #available(iOS 26.4, *) {
                CarPlayConnectionState.shared.supportsVideoPlayback = sessionConfig.supportsVideoPlayback
            } else {
                CarPlayConnectionState.shared.supportsVideoPlayback = false
            }
            self.speedGuard.start()
            self.liveCover.reconfigure()
            self.configureNowPlayingTemplate()
            self.setupRootTabBar()
            self.bindLiveUpdates()
        }
    }

    nonisolated public func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        Task { @MainActor in
            self.cancellables.removeAll()
            self.sessionConfiguration = nil
            self.interfaceController = nil
            CarPlayConnectionState.shared.isConnected = false
            CarPlayConnectionState.shared.supportsVideoPlayback = false
        }
    }

    public func sessionConfiguration(
        _ sessionConfiguration: CPSessionConfiguration,
        limitedUserInterfacesChanged limitedUserInterfaces: CPLimitableUserInterface
    ) {
        if #available(iOS 26.4, *) {
            CarPlayConnectionState.shared.supportsVideoPlayback = sessionConfiguration.supportsVideoPlayback
        }
        refreshDisplayList()
    }

    private func setupRootTabBar() {
        let watchTab = CPListTemplate(title: "Watch & Videos", sections: buildWatchSections())
        watchTab.tabTitle = "Videos"
        watchTab.tabImage = UIImage(systemName: "play.rectangle.fill")
        self.watchListTemplate = watchTab

        let nowPlayingTab = CPNowPlayingTemplate.shared
        nowPlayingTab.tabTitle = "Now Playing"
        nowPlayingTab.tabImage = UIImage(systemName: "waveform")

        let displayTab = CPListTemplate(title: "Display & Safety", sections: buildDisplaySections())
        displayTab.tabTitle = "Display"
        displayTab.tabImage = UIImage(systemName: "slider.horizontal.3")
        self.displayListTemplate = displayTab

        let tabBar = CPTabBarTemplate(templates: [watchTab, nowPlayingTab, displayTab])
        interfaceController?.setRootTemplate(tabBar, animated: true, completion: nil)
    }

    private func configureNowPlayingTemplate() {
        let nowPlaying = CPNowPlayingTemplate.shared
        nowPlaying.isUpNextButtonEnabled = true
        nowPlaying.isAlbumArtistButtonEnabled = false

        let skip15Icon = Self.khsSquircleIcon(
            systemName: "goforward.15",
            bgHex: 0xD4FA56,
            fgHex: 0x161715,
            size: 36
        )
        let skipBack10Icon = Self.khsSquircleIcon(
            systemName: "gobackward.10",
            bgHex: 0x161715,
            fgHex: 0xD4FA56,
            size: 36
        )

        let backButton = CPNowPlayingImageButton(image: skipBack10Icon) { _ in
            Task { @MainActor in
                SharedPlayer.shared.seek(by: -10)
            }
        }
        let forwardButton = CPNowPlayingImageButton(image: skip15Icon) { _ in
            Task { @MainActor in
                SharedPlayer.shared.seek(by: 15)
            }
        }
        nowPlaying.updateNowPlayingButtons([backButton, forwardButton])
    }

    private func bindLiveUpdates() {
        cancellables.removeAll()

        playerStore.$entries
            .combineLatest(playerStore.$currentIndex, playerStore.$isPlaying)
            .sink { [weak self] _, _, _ in
                self?.refreshWatchList()
            }
            .store(in: &cancellables)

        displayStore.$display
            .combineLatest(speedGuard.$state, speedGuard.$speedKmh)
            .sink { [weak self] _, _, _ in
                self?.refreshDisplayList()
            }
            .store(in: &cancellables)
    }

    private func refreshWatchList() {
        watchListTemplate?.updateSections(buildWatchSections())
    }

    private func refreshDisplayList() {
        displayListTemplate?.updateSections(buildDisplaySections())
    }

    private func buildWatchSections() -> [CPListSection] {
        let entries = playerStore.entries
        var playlistItems: [CPListItem] = []

        if entries.isEmpty {
            let emptyItem = CPListItem(
                text: "No saved videos yet",
                detailText: "Add files or URLs in Watch Videos on iPhone",
                image: Self.khsSquircleIcon(systemName: "film", bgHex: 0xE8E9E4, fgHex: 0x161715)
            )
            emptyItem.handler = { _, completion in completion() }
            playlistItems.append(emptyItem)
        } else {
            for (idx, entry) in entries.enumerated() {
                let active = idx == playerStore.currentIndex
                let status = active ? (playerStore.isPlaying ? "Playing now" : "Paused · Tap to resume") : "Tap to play"
                let item = CPListItem(
                    text: entry.title,
                    detailText: status,
                    image: Self.khsSquircleIcon(
                        systemName: active ? "speaker.wave.2.fill" : "play.fill",
                        bgHex: active ? 0xD4FA56 : 0x161715,
                        fgHex: active ? 0x161715 : 0xD4FA56
                    )
                )
                item.isPlaying = active && playerStore.isPlaying
                if #available(iOS 26.4, *) {
                    let action: CPPlaybackConfiguration.Action = active
                        ? (playerStore.isPlaying ? .pause : .play)
                        : .play
                    let elapsed = active ? CMTime(seconds: playerStore.currentTime, preferredTimescale: 600) : .zero
                    let dur = active && playerStore.duration > 0
                        ? CMTime(seconds: playerStore.duration, preferredTimescale: 600)
                        : .zero
                    item.playbackConfiguration = CPPlaybackConfiguration(
                        preferredPresentation: .video,
                        playbackAction: action,
                        elapsedTime: elapsed,
                        duration: dur
                    )
                }
                item.handler = { [weak self] _, completion in
                    Task { @MainActor in
                        self?.playerStore.play(at: idx)
                        self?.pushNowPlaying()
                        completion()
                    }
                }
                playlistItems.append(item)
            }
        }

        let testVideoItem = CPListItem(
            text: "Bundled Test Video",
            detailText: "test-pattern.mp4 · Persian subtitles ready",
            image: Self.khsSquircleIcon(systemName: "tv.fill", bgHex: 0xC9EDCF, fgHex: 0x163C26)
        )
        if #available(iOS 26.4, *) {
            testVideoItem.playbackConfiguration = CPPlaybackConfiguration(
                preferredPresentation: .video,
                playbackAction: .play,
                elapsedTime: .zero,
                duration: .zero
            )
        }
        testVideoItem.handler = { [weak self] _, completion in
            Task { @MainActor in
                self?.playerStore.playBundledTestVideo()
                self?.pushNowPlaying()
                completion()
            }
        }

        let streamURL = AppSettingsStore.shared.settings.testStreamURL
        let streamItem = CPListItem(
            text: "Test HLS Stream",
            detailText: streamURL,
            image: Self.khsSquircleIcon(systemName: "dot.radiowaves.left.and.right", bgHex: 0xB9DDF5, fgHex: 0x173C57)
        )
        if #available(iOS 26.4, *) {
            streamItem.playbackConfiguration = CPPlaybackConfiguration(
                preferredPresentation: .video,
                playbackAction: .play,
                elapsedTime: .zero,
                duration: .zero
            )
        }
        streamItem.handler = { [weak self] _, completion in
            Task { @MainActor in
                self?.playerStore.openURL(streamURL, title: "Test HLS Stream")
                self?.pushNowPlaying()
                completion()
            }
        }

        let skipForwardItem = CPListItem(
            text: "Skip Forward +15s",
            detailText: "Jump 15 seconds ahead in active playback",
            image: Self.khsSquircleIcon(systemName: "goforward.15", bgHex: 0xD4FA56, fgHex: 0x161715)
        )
        skipForwardItem.handler = { _, completion in
            Task { @MainActor in
                SharedPlayer.shared.seek(by: 15)
                completion()
            }
        }

        return [
            CPListSection(items: playlistItems, header: "Phone Playlist", sectionIndexTitle: nil),
            CPListSection(items: [testVideoItem, streamItem, skipForwardItem], header: "Quick Play & Controls", sectionIndexTitle: nil)
        ]
    }

    private func buildDisplaySections() -> [CPListSection] {
        let d = displayStore.display

        let sideCardItem = CPListItem(
            text: "Side Card Rate: \(CarDisplay.cardLabel(d.cardFps))",
            detailText: "Tap to cycle Still → 1 → 2 → 4 fps",
            image: Self.khsSquircleIcon(systemName: "photo.on.rectangle", bgHex: 0xDED3F7, fgHex: 0x443567)
        )
        sideCardItem.handler = { [weak self] _, completion in
            Task { @MainActor in
                self?.displayStore.update { $0.cardFps = CarDisplay.cardRates.after($0.cardFps) }
                completion()
            }
        }

        let fitItem = CPListItem(
            text: "Picture Fit: \(d.fit.label)",
            detailText: d.fit.hint,
            image: Self.khsSquircleIcon(systemName: "aspectratio", bgHex: 0xF8E58D, fgHex: 0x514116)
        )
        fitItem.handler = { [weak self] _, completion in
            Task { @MainActor in
                self?.displayStore.update { $0.fit = CarFit.allCases.after($0.fit) }
                completion()
            }
        }

        let layoutItem = CPListItem(
            text: "Video Position: \(d.layout.label)",
            detailText: "Tap to cycle Full screen → Right → Left",
            image: Self.khsSquircleIcon(systemName: "rectangle.split.2x1", bgHex: 0xC9EDCF, fgHex: 0x163C26)
        )
        layoutItem.handler = { [weak self] _, completion in
            Task { @MainActor in
                self?.displayStore.update { $0.layout = CarLayout.allCases.after($0.layout) }
                completion()
            }
        }

        let speedText = speedGuard.speedKmh.map { String(format: "%.0f km/h", $0) } ?? "Waiting for GPS"
        let lockDetail: String
        switch speedGuard.state {
        case .clear:
            lockDetail = BuildConfig.drivingLockEnforced || d.safetyLock
                ? "Clear (\(speedText)) · Limit 30 km/h"
                : "Personal build · Optional lock off (\(speedText))"
        case .moving:
            lockDetail = "LOCKED (> 30 km/h) · Audio only (\(speedText))"
        case .needPermission:
            lockDetail = "LOCKED · Grant Location permission on iPhone"
        case .locationOff:
            lockDetail = "LOCKED · Turn on Location Services"
        }

        let lockItem = CPListItem(
            text: BuildConfig.drivingLockEnforced ? "Driving Lock: Always On" : "Driving Lock: \(d.safetyLock ? "On" : "Off")",
            detailText: lockDetail,
            image: Self.khsSquircleIcon(
                systemName: liveCover.isDrivingLocked ? "lock.fill" : "car.fill",
                bgHex: liveCover.isDrivingLocked ? 0x161715 : 0xD4FA56,
                fgHex: liveCover.isDrivingLocked ? 0xD4FA56 : 0x161715
            )
        )
        lockItem.handler = { [weak self] _, completion in
            Task { @MainActor in
                if !BuildConfig.drivingLockEnforced {
                    self?.displayStore.update { $0.safetyLock.toggle() }
                }
                completion()
            }
        }

        let videoSupported = CarPlayConnectionState.shared.supportsVideoPlayback
        let videoModeItem = CPListItem(
            text: videoSupported ? "CarPlay Video: Supported" : "CarPlay Video: Audio / Side Card",
            detailText: videoSupported
                ? "Vehicle allows CPPlaybackConfiguration.video while parked"
                : "Requires carplay-video entitlement & parked head unit support",
            image: Self.khsSquircleIcon(
                systemName: videoSupported ? "play.tv.fill" : "airplayvideo",
                bgHex: videoSupported ? 0xD4FA56 : 0xB9DDF5,
                fgHex: videoSupported ? 0x161715 : 0x173C57
            )
        )
        videoModeItem.handler = { _, completion in completion() }

        return [
            CPListSection(items: [sideCardItem, fitItem, layoutItem], header: "Car Display Sync", sectionIndexTitle: nil),
            CPListSection(items: [lockItem, videoModeItem], header: "Safety & Video Capability", sectionIndexTitle: nil)
        ]
    }

    private func pushNowPlaying() {
        guard let interfaceController else { return }
        if !(interfaceController.topTemplate is CPNowPlayingTemplate) {
            interfaceController.pushTemplate(CPNowPlayingTemplate.shared, animated: true, completion: nil)
        }
    }

    public static func khsSquircleIcon(
        systemName: String,
        bgHex: UInt32,
        fgHex: UInt32,
        size: CGFloat = 44
    ) -> UIImage {
        let targetSize = CGSize(width: size, height: size)
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            let rect = CGRect(origin: .zero, size: targetSize)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: size * 0.28)
            UIColor(hex: bgHex).setFill()
            path.fill()

            let config = UIImage.SymbolConfiguration(pointSize: size * 0.45, weight: .bold)
            if let symbol = UIImage(systemName: systemName, withConfiguration: config)?
                .withTintColor(UIColor(hex: fgHex), renderingMode: .alwaysOriginal) {
                let sSize = symbol.size
                symbol.draw(at: CGPoint(x: (size - sSize.width) / 2, y: (size - sSize.height) / 2))
            }
        }
    }
}
