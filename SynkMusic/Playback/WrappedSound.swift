import AVFoundation
import Foundation

/// The music behind the Wrapped slides. Each song plays its preview when it has
/// one, else the library track from its start point, and loops; a new song
/// crossfades in over 400 ms once it is ready, and a song that fails leaves the
/// last one playing. Volume 70%, mute remembered.
@MainActor
final class WrappedSound: ObservableObject {
    static let level: Float = 0.7
    private static let mutedKey = "synk.wrapped.muted"

    /// What is audible now, for the now playing pill.
    @Published private(set) var song: WrappedSongRef?
    @Published private(set) var muted = UserDefaults.standard.bool(forKey: WrappedSound.mutedKey)

    private var live: Deck?
    private var incoming: Deck?
    private var leaving: [Deck] = []
    private var fade: Task<Void, Never>?
    private var latest = 0
    private var running = false

    private final class Deck {
        let song: WrappedSongRef
        let player: AVPlayer
        let from: Double
        let token: Int
        var status: NSKeyValueObservation?
        var end: NSObjectProtocol?

        init(song: WrappedSongRef, player: AVPlayer, from: Double, token: Int) {
            self.song = song; self.player = player; self.from = from; self.token = token
        }

        func tearDown() {
            player.pause()
            status?.invalidate()
            status = nil
            if let end { NotificationCenter.default.removeObserver(end) }
            end = nil
            player.replaceCurrentItem(with: nil)
        }
    }

    /// Takes over the audio: SYNK's own player pauses and stays paused.
    func start() {
        running = true
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)
        let main = PlayerController.shared
        if main.current != nil { main.pause() }
    }

    /// Crossfades to `next`; nil, or a song with nothing to play, keeps the current one.
    func play(_ next: WrappedSongRef?) {
        guard running, let next, next.playable else { return }
        let target = incoming?.song ?? live?.song
        if let target, target.key == next.key { return }
        let url: URL
        let from: Double
        if let p = next.previewURL {
            url = p
            from = 0
        } else if let s = next.streamURL {
            url = s
            from = next.start
        } else {
            return
        }
        latest += 1
        incoming?.tearDown()
        let item = AVPlayerItem(asset: AVURLAsset(url: url, options: [AVURLAssetHTTPUserAgentKey: API.userAgent]))
        item.preferredForwardBufferDuration = 8
        let player = AVPlayer(playerItem: item)
        player.volume = 0
        player.isMuted = muted
        let deck = Deck(song: next, player: player, from: from, token: latest)
        deck.status = item.observe(\.status, options: [.initial, .new]) { [weak self, weak deck] it, _ in
            let st = it.status
            Task { @MainActor in
                guard let self, let deck, self.incoming === deck else { return }
                if st == .readyToPlay { self.ready(deck) }
                if st == .failed { self.failed(deck) }
            }
        }
        deck.end = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak player] _ in
            player?.seek(to: CMTime(seconds: from, preferredTimescale: 1000))
            player?.play()
        }
        incoming = deck
        if live == nil { player.play() }
    }

    func toggleMute() {
        muted.toggle()
        UserDefaults.standard.set(muted, forKey: WrappedSound.mutedKey)
        for d in [live, incoming].compactMap({ $0 }) + leaving { d.player.isMuted = muted }
    }

    /// Silence for the background or when the story closes; play() works again after start().
    func stop() {
        running = false
        latest += 1
        fade?.cancel()
        fade = nil
        for d in [live, incoming].compactMap({ $0 }) + leaving { d.tearDown() }
        live = nil
        incoming = nil
        leaving = []
        song = nil
    }

    private func ready(_ d: Deck) {
        incoming = nil
        Task {
            if d.from > 0 {
                _ = await d.player.seek(to: CMTime(seconds: d.from, preferredTimescale: 1000))
            }
            guard running, d.token == latest else {
                d.tearDown()
                return
            }
            d.player.play()
            crossfade(to: d)
        }
    }

    private func failed(_ d: Deck) {
        incoming = nil
        DebugLog.shared.add("wrapped sound: \(d.song.name) would not play", issue: false)
        d.tearDown()
    }

    private func crossfade(to d: Deck) {
        if let old = live { leaving.append(old) }
        live = d
        song = d.song
        fade?.cancel()
        let olds = leaving
        let levels = olds.map { $0.player.volume }
        let startLevel = d.player.volume
        fade = Task { [weak self] in
            let steps = 20
            for i in 1...steps {
                try? await Task.sleep(nanoseconds: 20_000_000)
                if Task.isCancelled { return }
                let f = Float(i) / Float(steps)
                d.player.volume = startLevel + (WrappedSound.level - startLevel) * f
                for (k, o) in olds.enumerated() { o.player.volume = levels[k] * (1 - f) }
            }
            for o in olds { o.tearDown() }
            self?.leaving.removeAll { r in olds.contains { $0 === r } }
        }
    }
}
