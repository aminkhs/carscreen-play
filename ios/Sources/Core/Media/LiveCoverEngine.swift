import AVFoundation
import Combine
import CoreImage
import CoreVideo
import MediaPlayer
import UIKit

@MainActor
public final class LiveCoverEngine: ObservableObject {
    public static let shared = LiveCoverEngine()

    private let playerStore = SharedPlayer.shared
    private let displayStore = SharedCarDisplayStore.shared
    private let speedGuard = CoreLocationSpeedGuard.shared

    private let renderQueue = DispatchQueue(label: "com.cartvlab.livecover", qos: .utility)
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    private var videoOutput: AVPlayerItemVideoOutput?
    private var attachedItem: AVPlayerItem?
    private var timer: DispatchSourceTimer?
    private var cancellables = Set<AnyCancellable>()
    private var lastArtwork: MPMediaItemArtwork?
    private var lastLockedArtwork: MPMediaItemArtwork?
    private var commandsRegistered = false

    private init() {
        setupRemoteCommands()
        bindPublishers()
        reconfigure()
    }

    public var isDrivingLocked: Bool {
        let enforced = BuildConfig.drivingLockEnforced || displayStore.display.safetyLock
        guard enforced else { return false }
        // Same rule as Android side card: fail closed when location is missing/off or speed > 30 km/h
        if speedGuard.state.isLocked { return true }
        if !speedGuard.hasLocationPermission || !speedGuard.locationServicesEnabled { return true }
        return false
    }

    private func bindPublishers() {
        playerStore.$currentItemToken
            .sink { [weak self] _ in self?.reattachVideoOutput() }
            .store(in: &cancellables)

        playerStore.$isPlaying
            .sink { [weak self] _ in self?.updateNowPlayingInfo(artwork: nil) }
            .store(in: &cancellables)

        displayStore.$display
            .sink { [weak self] _ in self?.reconfigure() }
            .store(in: &cancellables)

        speedGuard.$state
            .sink { [weak self] _ in self?.reconfigure() }
            .store(in: &cancellables)
    }

    private func setupRemoteCommands() {
        guard !commandsRegistered else { return }
        commandsRegistered = true
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.isEnabled = true
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                if !SharedPlayer.shared.isPlaying { SharedPlayer.shared.togglePlayPause() }
                self?.updateNowPlayingInfo(artwork: nil)
            }
            return .success
        }

        center.pauseCommand.isEnabled = true
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                SharedPlayer.shared.pause()
                self?.updateNowPlayingInfo(artwork: nil)
            }
            return .success
        }

        center.togglePlayPauseCommand.isEnabled = true
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                SharedPlayer.shared.togglePlayPause()
                self?.updateNowPlayingInfo(artwork: nil)
            }
            return .success
        }

        center.nextTrackCommand.isEnabled = true
        center.nextTrackCommand.addTarget { _ in
            Task { @MainActor in SharedPlayer.shared.nextTrack() }
            return .success
        }

        center.previousTrackCommand.isEnabled = true
        center.previousTrackCommand.addTarget { _ in
            Task { @MainActor in SharedPlayer.shared.previousTrack() }
            return .success
        }

        center.skipForwardCommand.isEnabled = true
        center.skipForwardCommand.preferredIntervals = [15]
        center.skipForwardCommand.addTarget { _ in
            Task { @MainActor in SharedPlayer.shared.seek(by: 15) }
            return .success
        }

        center.skipBackwardCommand.isEnabled = true
        center.skipBackwardCommand.preferredIntervals = [10]
        center.skipBackwardCommand.addTarget { _ in
            Task { @MainActor in SharedPlayer.shared.seek(by: -10) }
            return .success
        }
    }

    public func reconfigure() {
        reattachVideoOutput()
        stopTimer()

        if isDrivingLocked {
            let artwork = audioOnlyArtwork()
            lastArtwork = artwork
            updateNowPlayingInfo(artwork: artwork)
            return
        }

        let fps = displayStore.display.cardFps
        if fps <= 0 {
            captureSingleFrame()
            return
        }

        startTimer(fps: fps)
    }

    private func reattachVideoOutput() {
        if let oldItem = attachedItem, let oldOutput = videoOutput {
            oldItem.remove(oldOutput)
        }
        attachedItem = nil
        videoOutput = nil

        guard let item = playerStore.player.currentItem else {
            updateNowPlayingInfo(artwork: isDrivingLocked ? audioOnlyArtwork() : nil)
            return
        }

        let attrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        let output = AVPlayerItemVideoOutput(pixelBufferAttributes: attrs)
        item.add(output)
        attachedItem = item
        videoOutput = output
    }

    private func startTimer(fps: Int) {
        let clampedFps = max(1, min(fps, 4))
        let intervalMs = 1000 / clampedFps
        let t = DispatchSource.makeTimerSource(queue: renderQueue)
        t.schedule(deadline: .now() + .milliseconds(250), repeating: .milliseconds(intervalMs))
        t.setEventHandler { [weak self] in
            Task { @MainActor [weak self] in
                self?.captureSingleFrame()
            }
        }
        t.resume()
        timer = t
    }

    private func stopTimer() {
        timer?.cancel()
        timer = nil
    }

    private func captureSingleFrame() {
        if isDrivingLocked {
            let lockedArt = audioOnlyArtwork()
            updateNowPlayingInfo(artwork: lockedArt)
            return
        }

        guard let output = videoOutput,
              let item = attachedItem,
              item.status == .readyToPlay else {
            updateNowPlayingInfo(artwork: nil)
            return
        }

        let hostTime = CACurrentMediaTime()
        let itemTime = output.itemTime(forHostTime: hostTime)
        guard itemTime.isValid, output.hasNewPixelBuffer(forItemTime: itemTime),
              let buffer = output.copyPixelBuffer(forItemTime: itemTime, itemTimeForDisplay: nil) else {
            updateNowPlayingInfo(artwork: nil)
            return
        }

        let ciImage = CIImage(cvPixelBuffer: buffer)
        let context = ciContext
        renderQueue.async { [weak self] in
            guard let self,
                  let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return }
            let targetSize = CGSize(width: 480, height: 270)
            let renderer = UIGraphicsImageRenderer(size: targetSize)
            let scaled = renderer.image { _ in
                UIColor(hex: 0x161715).setFill()
                UIRectFill(CGRect(origin: .zero, size: targetSize))
                let raw = UIImage(cgImage: cgImage)
                let rect = Self.aspectFitRect(imageSize: raw.size, in: targetSize)
                raw.draw(in: rect)
            }
            let artwork = MPMediaItemArtwork(boundsSize: targetSize) { _ in scaled }
            Task { @MainActor [weak self] in
                self?.lastArtwork = artwork
                self?.updateNowPlayingInfo(artwork: artwork)
            }
        }
    }

    private func updateNowPlayingInfo(artwork: MPMediaItemArtwork?) {
        var info = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:]
        info[MPMediaItemPropertyTitle] = playerStore.currentEntry?.title ?? "CarScreen Play"
        info[MPMediaItemPropertyArtist] = isDrivingLocked
            ? "Audio only · Driving lock (30 km/h)"
            : "CarScreen Play"
        info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = playerStore.currentTime
        if playerStore.duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = playerStore.duration
        }
        info[MPNowPlayingInfoPropertyPlaybackRate] = playerStore.isPlaying ? 1.0 : 0.0
        if let art = artwork ?? lastArtwork {
            info[MPMediaItemPropertyArtwork] = art
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    public func audioOnlyArtwork() -> MPMediaItemArtwork {
        if let cached = lastLockedArtwork { return cached }
        let size = CGSize(width: 480, height: 270)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            UIColor(hex: 0x161715).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))

            let circleSize: CGFloat = 128
            let circleRect = CGRect(
                x: (size.width - circleSize) / 2,
                y: (size.height - circleSize) / 2 - 14,
                width: circleSize,
                height: circleSize
            )
            UIColor(hex: 0xD4FA56).setFill()
            ctx.cgContext.fillEllipse(in: circleRect)

            let config = UIImage.SymbolConfiguration(pointSize: 54, weight: .bold)
            if let symbol = UIImage(systemName: "speaker.wave.2.fill", withConfiguration: config)?
                .withTintColor(UIColor(hex: 0x161715), renderingMode: .alwaysOriginal) {
                let iconSize = symbol.size
                let iconOrigin = CGPoint(
                    x: circleRect.midX - iconSize.width / 2,
                    y: circleRect.midY - iconSize.height / 2
                )
                symbol.draw(at: iconOrigin)
            }

            let text = "AUDIO ONLY · > 30 KM/H" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 16, weight: .bold),
                .foregroundColor: UIColor(hex: 0xD4FA56)
            ]
            let textSize = text.size(withAttributes: attrs)
            text.draw(
                at: CGPoint(x: (size.width - textSize.width) / 2, y: circleRect.maxY + 14),
                withAttributes: attrs
            )
        }
        let artwork = MPMediaItemArtwork(boundsSize: size) { _ in image }
        lastLockedArtwork = artwork
        return artwork
    }

    private nonisolated static func aspectFitRect(imageSize: CGSize, in bounds: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0 else {
            return CGRect(origin: .zero, size: bounds)
        }
        let scale = min(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(x: (bounds.width - w) / 2, y: (bounds.height - h) / 2, width: w, height: h)
    }
}
