import CarPlay
import UIKit
import AVFoundation
import MediaPlayer
import Combine

@MainActor
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate, CPSessionConfigurationDelegate {
    private var controller: CPInterfaceController?
    private var session: CPSessionConfiguration?
    private var libraryObservation: AnyCancellable?
    private var list: CPListTemplate?
    private var player: AVPlayer?
    private var current: LibraryItem?
    private var timeObserver: Any?
    private var playing = false
    private var duration = CMTime.zero
    private var position = CMTime.zero
    private var commandTargets: [(MPRemoteCommand, Any)] = []

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene,
                                  didConnect interfaceController: CPInterfaceController) {
        controller = interfaceController
        session = CPSessionConfiguration(delegate: self)
        CarPlayState.shared.isConnected = true
        installRootTemplate(on: interfaceController)
        refreshList()
        libraryObservation = ServiceLibrary.shared.$items.dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refreshList() }
    }

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene,
                                  didDisconnectInterfaceController interfaceController: CPInterfaceController) {
        stopPlayback()
        libraryObservation = nil
        controller = nil
        list = nil
        session = nil
        CarPlayState.shared.isConnected = false
    }

    private func installRootTemplate(on interfaceController: CPInterfaceController) {
        let placeholder = CPListItem(text: VideoText.t("No videos"), detailText: VideoText.t("Import a video in Files on your iPhone"))
        let videos = CPListTemplate(title: VideoText.t("Videos"), sections: [CPListSection(items: [placeholder])])
        videos.tabTitle = VideoText.t("Videos")
        videos.tabImage = UIImage(systemName: "play.rectangle")
        list = videos

        let info = CPListItem(text: VideoText.t("CarPlay video requires a supported vehicle"),
                              detailText: VideoText.t("Screen preview stays on iPhone. CarPlay Video only plays supported video files."))
        let settings = CPListTemplate(title: "drb carply", sections: [CPListSection(items: [info])])
        settings.tabTitle = L10n.t("Settings")
        settings.tabImage = UIImage(systemName: "info.circle")
        let tabs = CPTabBarTemplate(templates: [videos, settings])
        interfaceController.setRootTemplate(tabs, animated: false) { [weak self, weak interfaceController] success, error in
            if !success {
                print("drb CarPlay tab root failed: \(String(describing: error))")
                Task { @MainActor in
                    guard let self, let interfaceController, self.controller === interfaceController else { return }
                    interfaceController.setRootTemplate(videos, animated: false) { ok, fallbackError in
                        if !ok { print("drb CarPlay list root failed: \(String(describing: fallbackError))") }
                    }
                }
            }
        }
    }

    private var videoSupported: Bool {
        if #available(iOS 26.4, *) { return session?.supportsVideoPlayback == true }
        return false
    }

    private func refreshList() {
        guard let controller else { return }
        let videos = ServiceLibrary.shared.items.filter { $0.kind == .video }
        let sections: [CPListSection]
        if videos.isEmpty {
            sections = [CPListSection(items: [CPListItem(text: VideoText.t("No videos"), detailText: VideoText.t("Import a video in Files on your iPhone"))])]
        } else {
            let rows = videos.map { video -> CPListItem in
                let row = CPListItem(text: video.title, detailText: current?.id == video.id && playing ? VideoText.t("Playing") : nil)
                if #available(iOS 26.4, *) {
                    row.playbackConfiguration = CPPlaybackConfiguration(
                        preferredPresentation: videoSupported ? .video : .audio,
                        playbackAction: current?.id == video.id && playing ? .pause : .play,
                        elapsedTime: current?.id == video.id ? position : .zero,
                        duration: current?.id == video.id ? duration : .zero)
                }
                row.handler = { [weak self] _, completion in
                    self?.toggle(video)
                    completion()
                }
                return row
            }
            sections = [CPListSection(items: rows)]
        }
        if let list {
            list.updateSections(sections)
        } else {
            let template = CPListTemplate(title: "drb carply", sections: sections)
            list = template
            controller.setRootTemplate(template, animated: false, completion: nil)
        }
    }

    private func toggle(_ item: LibraryItem) {
        if current?.id == item.id, let player {
            if playing { player.pause(); playing = false }
            else { player.play(); playing = true }
            publishPlayback()
            refreshList()
            return
        }
        stopPlayback()
        AudioPlayback.shared.stop()
        let asset = AVURLAsset(url: ServiceLibrary.shared.url(for: item))
        let newPlayer = AVPlayer(playerItem: AVPlayerItem(asset: asset))
        newPlayer.allowsExternalPlayback = true
        player = newPlayer
        current = item
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch { }
        timeObserver = newPlayer.addPeriodicTimeObserver(forInterval: CMTime(seconds: 1, preferredTimescale: 600), queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self else { return }
                self.position = time
                self.publishPlayback()
            }
        }
        Task { @MainActor [weak self] in
            guard let value = try? await asset.load(.duration), value.isNumeric,
                  let self, self.current?.id == item.id else { return }
            self.duration = value
            self.refreshList()
        }
        installCommands()
        newPlayer.play()
        playing = true
        publishPlayback()
        refreshList()
    }

    private func installCommands() {
        let commands = MPRemoteCommandCenter.shared()
        let actions: [(MPRemoteCommand, Bool)] = [(commands.playCommand, true), (commands.pauseCommand, false)]
        for (command, shouldPlay) in actions {
            let target = command.addTarget { [weak self] _ in
                Task { @MainActor in
                    guard let self, let player = self.player else { return }
                    if shouldPlay { player.play() } else { player.pause() }
                    self.playing = shouldPlay
                    self.publishPlayback()
                    self.refreshList()
                }
                return .success
            }
            commandTargets.append((command, target))
        }
    }

    private func publishPlayback() {
        guard let current else { return }
        var info: [String: Any] = [MPMediaItemPropertyTitle: current.title,
                                  MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0,
                                  MPNowPlayingInfoPropertyElapsedPlaybackTime: max(0, position.seconds.isFinite ? position.seconds : 0)]
        if duration.isNumeric { info[MPMediaItemPropertyPlaybackDuration] = duration.seconds }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func stopPlayback() {
        if let timeObserver, let player { player.removeTimeObserver(timeObserver) }
        timeObserver = nil
        player?.pause()
        player = nil
        current = nil
        playing = false
        position = .zero
        duration = .zero
        for (command, target) in commandTargets { command.removeTarget(target) }
        commandTargets.removeAll()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }
}
