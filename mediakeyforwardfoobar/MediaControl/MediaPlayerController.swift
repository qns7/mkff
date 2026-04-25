import Foundation
import MediaPlayer
import Darwin

final class MediaPlayerController {

    let preferences: AppPreferences
    private let foobar = FoobarBridge()

    var foobarIsRunning: Bool { foobar.isRunning }

    init(preferences: AppPreferences) {
        self.preferences = preferences
        claimMediaRemoteExclusivity()
        setupRemoteCommands()
    }

    // MARK: - Private MediaRemote exclusivity

    private func claimMediaRemoteExclusivity() {
        guard let handle = dlopen(
            "/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote",
            RTLD_LAZY | RTLD_GLOBAL
        ) else { return }
        typealias BoolFn = @convention(c) (Bool) -> Void
        if let sym = dlsym(handle, "MRMediaRemoteSetCanBeNowPlayingApplication") {
            unsafeBitCast(sym, to: BoolFn.self)(true)
        }
        if let sym = dlsym(handle, "MRMediaRemoteSetNowPlayingApplicationOverrideEnabled") {
            unsafeBitCast(sym, to: BoolFn.self)(true)
        }
    }

    // MARK: - CGEventTap pathway

    func handleEvent(_ event: MediaKeyEvent) {
        guard preferences.pauseMode != .paused else { return }
        guard foobar.isRunning else { return }
        guard event.isPressed else { return }

        switch event.keyCode {
        case .play:               foobar.playPause()
        case .next, .fast:        foobar.nextTrack()
        case .previous, .rewind:  foobar.previousTrack()
        }
    }

    // MARK: - MPRemoteCommandCenter pathway

    private func setupRemoteCommands() {
        let c = MPRemoteCommandCenter.shared()
        c.togglePlayPauseCommand.isEnabled = true
        c.playCommand.isEnabled            = true
        c.pauseCommand.isEnabled           = true
        c.nextTrackCommand.isEnabled       = true
        c.previousTrackCommand.isEnabled   = true

        c.togglePlayPauseCommand.addTarget { [weak self] _ in self?.sendPlayPause()  ?? .noActionableNowPlayingItem }
        c.playCommand.addTarget            { [weak self] _ in self?.sendPlayPause()  ?? .noActionableNowPlayingItem }
        c.pauseCommand.addTarget           { [weak self] _ in self?.sendPlayPause()  ?? .noActionableNowPlayingItem }
        c.nextTrackCommand.addTarget       { [weak self] _ in self?.sendNext()       ?? .noActionableNowPlayingItem }
        c.previousTrackCommand.addTarget   { [weak self] _ in self?.sendPrevious()   ?? .noActionableNowPlayingItem }

        MPNowPlayingInfoCenter.default().playbackState = .playing
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPNowPlayingInfoPropertyMediaType: MPNowPlayingInfoMediaType.audio.rawValue,
            MPNowPlayingInfoPropertyPlaybackRate: 1.0,
            MPMediaItemPropertyPlaybackDuration: 86400.0,
        ]
    }

    // MARK: - Dispatch helpers

    private func sendPlayPause() -> MPRemoteCommandHandlerStatus {
        guard preferences.pauseMode != .paused, foobar.isRunning else { return .noActionableNowPlayingItem }
        foobar.playPause()
        return .success
    }

    private func sendNext() -> MPRemoteCommandHandlerStatus {
        guard preferences.pauseMode != .paused, foobar.isRunning else { return .noActionableNowPlayingItem }
        foobar.nextTrack()
        return .success
    }

    private func sendPrevious() -> MPRemoteCommandHandlerStatus {
        guard preferences.pauseMode != .paused, foobar.isRunning else { return .noActionableNowPlayingItem }
        foobar.previousTrack()
        return .success
    }
}
