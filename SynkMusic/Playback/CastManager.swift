import Combine
import Foundation
import GoogleCast

struct CastTarget: Identifiable, Equatable {
    let id: String
    let name: String
}

/// Opens SYNK's screen (synkmusic.co.uk/cast/receiver) on a Google Cast device and
/// signs it in. From then on the TV is a normal SYNK device that plays by itself,
/// controlled through CdcClient. A port of Android's CastManager.
@MainActor
final class CastManager: ObservableObject {
    static let shared = CastManager()
    private static let screenAppId = "A104BDF1"
    private static let namespace = "urn:x-cast:uk.co.synkmusic"

    @Published private(set) var devices: [CastTarget] = []
    @Published private(set) var connecting: CastTarget?
    @Published private(set) var connected: CastTarget?
    /// The SYNK device the TV joined as.
    @Published private(set) var screenId: String?
    /// Why the last try did not work, shown in the devices panel.
    @Published private(set) var problem: String?

    private let cdc = CdcClient.shared
    private let player = PlayerController.shared
    private let events = CastEvents()
    private var found: [GCKDevice] = []
    private var channel: ScreenChannel?
    private var started = false
    private var joinTask: Task<Void, Never>?
    private var follow: AnyCancellable?
    /// What the TV last played, to carry on here when casting ends.
    private var lastSeen: RemotePlaybackState?

    /// Looks for devices, only while the devices panel is open. iOS asks for
    /// local network access the first time, so nothing starts before that.
    func watch() {
        problem = nil
        if !started {
            started = true
            let options = GCKCastOptions(discoveryCriteria: GCKDiscoveryCriteria(applicationID: CastManager.screenAppId))
            options.disableDiscoveryAutostart = true
            options.startDiscoveryAfterFirstTapOnCastButton = false
            options.stopReceiverApplicationWhenEndingSession = true
            options.disableAnalyticsLogging = true
            GCKCastContext.setSharedInstanceWith(options)
            events.handler = { [weak self] in self?.handle($0) }
            GCKCastContext.sharedInstance().sessionManager.add(events)
            GCKCastContext.sharedInstance().discoveryManager.add(events)
        }
        GCKCastContext.sharedInstance().discoveryManager.startDiscovery()
        listDevices()
    }

    func unwatch() {
        guard started else { return }
        GCKCastContext.sharedInstance().discoveryManager.stopDiscovery()
    }

    func cast(to target: CastTarget) {
        guard connecting == nil, let device = found.first(where: { $0.uniqueID == target.id }) else { return }
        connecting = target
        problem = nil
        if !GCKCastContext.sharedInstance().sessionManager.startSession(with: device) {
            connecting = nil
            problem = "Could not connect to that device"
        }
    }

    func stop() {
        guard started else { return }
        _ = GCKCastContext.sharedInstance().sessionManager.endSessionAndStopCasting(true)
    }

    private func listDevices() {
        let manager = GCKCastContext.sharedInstance().discoveryManager
        found = (0..<manager.deviceCount).map { manager.device(at: $0) }
        devices = found.map { CastTarget(id: $0.uniqueID, name: $0.friendlyName ?? "TV") }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func handle(_ event: CastEvents.Event) {
        switch event {
        case .devices: listDevices()
        case .connecting(let session): connecting = target(session)
        case .started(let session): join(session, resumed: false)
        case .resumed(let session): join(session, resumed: true)
        case .failed:
            problem = "Could not connect to that device"
            left()
        case .ended: left()
        }
    }

    private func target(_ session: GCKCastSession) -> CastTarget {
        CastTarget(id: session.device.uniqueID, name: session.device.friendlyName ?? "TV")
    }

    private func join(_ session: GCKCastSession, resumed: Bool) {
        let target = target(session)
        connecting = target
        joinTask?.cancel()
        if let channel { session.remove(channel) }
        let channel = ScreenChannel(namespace: CastManager.namespace)
        channel.onMessage = { [weak self] in self?.received($0, target, resumed: resumed) }
        self.channel = channel
        session.add(channel)
        joinTask = Task { [weak self] in
            var message = ["type": "hello"]
            if !resumed {
                guard let code = try? await API.shared.castCode() else {
                    if !Task.isCancelled { self?.gaveUp("Could not start SYNK on that device") }
                    return
                }
                message = ["type": "join", "code": code, "name": target.name]
            }
            guard !Task.isCancelled, let data = try? JSONSerialization.data(withJSONObject: message) else { return }
            channel.post(String(decoding: data, as: UTF8.self))
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            if !Task.isCancelled { self?.gaveUp("SYNK did not start on that device") }
        }
    }

    private func received(_ text: String, _ target: CastTarget, resumed: Bool) {
        guard let msg = RealtimeJSON.parse(text) else { return }
        if msg.str("type") == "error" {
            gaveUp("SYNK could not sign in on that device")
            return
        }
        guard msg.str("type") == "ready", let screen = msg.str("deviceId"), !screen.isEmpty else { return }
        if screenId == screen && connecting == nil { return }
        joinTask?.cancel()
        connecting = nil
        connected = target
        screenId = screen
        followMusic(screen)
        guard !resumed else { return }
        joinTask = Task { [weak self] in
            for _ in 0..<50 {
                guard let self, !Task.isCancelled else { return }
                if self.cdc.devices.contains(where: { $0.deviceId == screen && $0.online }) {
                    self.cdc.transfer(to: screen)
                    return
                }
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
        }
    }

    /// Remembers what the TV plays, and closes its screen once the music moves to another device.
    private func followMusic(_ screen: String) {
        var wasThere = false
        follow = cdc.$activeId.combineLatest(cdc.$remoteState).receive(on: DispatchQueue.main).sink { [weak self] active, state in
            MainActor.assumeIsolated {
                guard let self else { return }
                if active == screen {
                    wasThere = true
                    if let state { self.lastSeen = state }
                } else if active != nil {
                    self.lastSeen = nil
                    if wasThere { self.stop() }
                }
            }
        }
    }

    private func gaveUp(_ message: String) {
        problem = message
        joinTask?.cancel()
        stop()
    }

    private func left() {
        joinTask?.cancel()
        follow = nil
        channel = nil
        connecting = nil
        connected = nil
        screenId = nil
        guard let last = lastSeen else { return }
        lastSeen = nil
        guard !last.queue.isEmpty, !player.isPlaying else { return }
        player.playQueue(last.queue, start: min(max(0, last.index), last.queue.count - 1), positionMs: last.position(), autoplay: false)
        player.setShuffle(last.shuffle)
    }
}

/// The Cast library's callbacks, which all come on the main thread. The selectors are
/// spelled out so that a name the library does not know fails the build.
private final class CastEvents: NSObject, GCKSessionManagerListener, GCKDiscoveryManagerListener {
    enum Event {
        case devices, failed, ended
        case connecting(GCKCastSession), started(GCKCastSession), resumed(GCKCastSession)
    }

    var handler: (@MainActor (Event) -> Void)?

    private func emit(_ event: Event) {
        MainActor.assumeIsolated { handler?(event) }
    }

    @objc(didUpdateDeviceList)
    func didUpdateDeviceList() { emit(.devices) }

    @objc(sessionManager:willStartCastSession:)
    func sessionManager(_ sessionManager: GCKSessionManager, willStart session: GCKCastSession) { emit(.connecting(session)) }

    @objc(sessionManager:didStartCastSession:)
    func sessionManager(_ sessionManager: GCKSessionManager, didStart session: GCKCastSession) { emit(.started(session)) }

    @objc(sessionManager:didFailToStartCastSession:withError:)
    func sessionManager(_ sessionManager: GCKSessionManager, didFailToStart session: GCKCastSession, withError error: Error) { emit(.failed) }

    @objc(sessionManager:didSuspendCastSession:withReason:)
    func sessionManager(_ sessionManager: GCKSessionManager, didSuspend session: GCKCastSession, with reason: GCKConnectionSuspendReason) { emit(.connecting(session)) }

    @objc(sessionManager:didResumeCastSession:)
    func sessionManager(_ sessionManager: GCKSessionManager, didResumeCastSession session: GCKCastSession) { emit(.resumed(session)) }

    @objc(sessionManager:didEndCastSession:withError:)
    func sessionManager(_ sessionManager: GCKSessionManager, didEnd session: GCKCastSession, withError error: Error?) { emit(.ended) }
}

/// SYNK's own messages to and from its screen, held back until the channel is open.
private final class ScreenChannel: GCKCastChannel {
    var onMessage: (@MainActor (String) -> Void)?
    private var waiting: String?

    func post(_ text: String) {
        if isConnected { sendTextMessage(text, error: nil) } else { waiting = text }
    }

    override func didConnect() {
        super.didConnect()
        guard let text = waiting else { return }
        waiting = nil
        sendTextMessage(text, error: nil)
    }

    override func didReceiveTextMessage(_ message: String) {
        MainActor.assumeIsolated { onMessage?(message) }
    }
}
