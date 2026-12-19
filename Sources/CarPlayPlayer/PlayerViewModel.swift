import Foundation
import AVFoundation
import MediaPlayer
import WebKit

@MainActor
final class PlayerViewModel: ObservableObject {
    @Published private(set) var currentIndex = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var isReady = false

    /// 開啟 App 時自動開始播放。由 ContentView 的 @AppStorage 同步進來。
    var autoplayEnabled = UserDefaults.standard.object(forKey: "autoplayEnabled") as? Bool ?? true
    /// 隨機播放：下一首隨機挑（不連續同一首）。由 ContentView 的 @AppStorage 同步進來。
    var shuffleEnabled = UserDefaults.standard.bool(forKey: "shuffleEnabled")

    /// 隨機模式下記住播過的順序，讓「上一首」能回到剛才那首。
    private var history: [Int] = []

    var currentSong: Song { playlist[currentIndex] }

    /// 由 YouTubeWebView 建立後注入。
    weak var webView: WKWebView?

    init() {
        configureAudioSession()
        configureRemoteCommands()
        updateNowPlaying()
    }

    // MARK: - 背景播放設定

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
        } catch {
            print("AVAudioSession 設定失敗: \(error)")
        }
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.play() }
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.pause() }
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.togglePlayPause() }
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.next() }
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.previous() }
            return .success
        }
    }

    private func updateNowPlaying() {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: currentSong.title,
            MPMediaItemPropertyArtist: currentSong.artist,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        info[MPNowPlayingInfoPropertyMediaType] = MPNowPlayingInfoMediaType.audio.rawValue
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = isPlaying ? .playing : .paused
    }

    // MARK: - 播放控制（透過 JS bridge 呼叫 YouTube IFrame Player）

    func togglePlayPause() {
        isPlaying ? pause() : play()
    }

    func play() {
        evaluate("player && player.playVideo()")
    }

    func pause() {
        evaluate("player && player.pauseVideo()")
    }

    func next() {
        history.append(currentIndex)
        if shuffleEnabled && playlist.count > 1 {
            var candidate = currentIndex
            while candidate == currentIndex {
                candidate = Int.random(in: playlist.indices)
            }
            currentIndex = candidate
        } else {
            currentIndex = (currentIndex + 1) % playlist.count
        }
        loadCurrent(autoplay: true)
    }

    func previous() {
        if shuffleEnabled, let last = history.popLast() {
            currentIndex = last
        } else {
            currentIndex = (currentIndex - 1 + playlist.count) % playlist.count
        }
        loadCurrent(autoplay: true)
    }

    func select(index: Int) {
        guard playlist.indices.contains(index) else { return }
        history.append(currentIndex)
        currentIndex = index
        loadCurrent(autoplay: true)
    }

    private func loadCurrent(autoplay: Bool) {
        updateNowPlaying()
        let id = currentSong.videoID
        if autoplay {
            evaluate("player && player.loadVideoById('\(id)')")
        } else {
            evaluate("player && player.cueVideoById('\(id)')")
        }
    }

    private func evaluate(_ js: String) {
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }

    // MARK: - JS bridge 回報

    /// state: YouTube PlayerState（-1 未開始, 0 結束, 1 播放, 2 暫停, 3 緩衝, 5 已 cue）
    func handlePlayerState(_ state: Int) {
        switch state {
        case 1:
            isPlaying = true
        case 0:
            isPlaying = false
            next() // 播完自動下一首
            return
        default:
            isPlaying = false
        }
        updateNowPlaying()
    }

    func handlePlayerReady() {
        isReady = true
        // 自動播放開關開啟時，player ready 後直接開始播。
        // 注意：iOS / YouTube 嵌入可能要求使用者先互動才出聲，
        // 若被擋住，按一次播放鍵即可，之後切歌會自動接續。
        loadCurrent(autoplay: autoplayEnabled)
    }
}
