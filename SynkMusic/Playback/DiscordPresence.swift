import Combine
import SwiftUI
import UIKit

/// Shows the playing song as the user's Discord status ("Listening to SYNK Music")
/// through Discord's Social SDK. The link to Discord belongs to the SYNK account:
/// it is approved once, from any SYNK app or the website, and the server hands
/// this app a short-lived Discord token (`/api/discord/...`).
///
/// Everything here runs on the main thread, including the SDK's callbacks,
/// which only fire inside `Discord_RunCallbacks`. The callbacks are plain C
/// functions, so they step back onto the main actor with `assumeIsolated`.
@MainActor
final class DiscordPresence: ObservableObject {
    static let shared = DiscordPresence()

    @Published private(set) var linked = false
    @Published private(set) var linking = false
    @Published private(set) var name = ""
    @Published private(set) var error: String?

    private static let applicationId: UInt64 = 1525518499772895413
    private static let idleDisconnect: TimeInterval = 300
    private static let recheck: TimeInterval = 60

    private var client = Discord_Client()
    private var started = false
    private var online = false
    private var connecting = false
    /// One new token per failed connection, not a loop.
    private var retried = false
    /// Track and start time (ms) Discord is showing.
    private var shownTrack = ""
    private var shownStart = 0
    private var idleSince: Date?
    private var lastCheck = Date.distantPast
    private var pump: Timer?
    private var watching: AnyCancellable?

    private struct Status: Decodable {
        var connected = false
        var username: String?
    }
    private struct LinkURL: Decodable { let url: String }
    private struct Token: Decodable { let accessToken: String }

    /// Called once when the app starts.
    func start() {
        guard !started else { return }
        started = true
        Discord_Client_Init(&client)
        Discord_Client_SetApplicationId(&client, Self.applicationId)
        Discord_Client_SetStatusChangedCallback(&client, { status, error, _, _ in
            let ready = status == Discord_Client_Status_Ready
            let failed = error != Discord_Client_Error_None
            MainActor.assumeIsolated { DiscordPresence.shared.statusChanged(ready: ready, failed: failed) }
        }, { _ in }, nil)

        // The player publishes just before it changes, so look on the next turn of the run loop.
        watching = PlayerController.shared.objectWillChange.sink { [weak self] _ in
            Task { @MainActor in self?.playerChanged() }
        }
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            // Coming back from approving the link in the browser, or after a while away.
            MainActor.assumeIsolated { self?.check() }
        }
        check()
    }

    /// Asks the SYNK server whether this account has Discord linked, and connects if it has.
    func check() {
        guard started else { return }
        lastCheck = Date()
        Task { @MainActor in
            guard let status: Status = try? await API.shared.get("discord") else { return }
            if status.connected {
                self.linked = true
                self.linking = false
                self.error = nil
                if self.name.isEmpty { self.name = status.username ?? "" }
                if self.idleSince == nil { self.idleSince = Date() }
                // Connect while the app is open, so the first song shows without a wait.
                self.connect()
                self.playerChanged()
            } else if self.linked {
                self.dropped(nil)
            }
        }
    }

    func link() {
        guard !linked, !linking else { return }
        Task { @MainActor in
            guard let link: LinkURL = try? await API.shared.send("discord/link"), let url = URL(string: link.url) else {
                self.error = "Could not start the Discord link. Try again."
                return
            }
            self.linking = true
            self.error = nil
            _ = await UIApplication.shared.open(url)
        }
    }

    /// The user gave up waiting on the approval page.
    func cancelLink() {
        linking = false
    }

    func unlink() {
        Task { @MainActor in
            try? await API.shared.sendVoid("discord", method: "DELETE")
            self.dropped(nil)
        }
    }

    /// The account is no longer linked: clear the status and close the connection.
    private func dropped(_ message: String?) {
        if online { Discord_Client_ClearRichPresence(&client) }
        linked = false
        linking = false
        name = ""
        error = message
        online = false
        connecting = false
        shownTrack = ""
        // Let the clear go out before the connection closes.
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            guard let self, !self.linked else { return }
            Discord_RunCallbacks()
            Discord_Client_Disconnect(&self.client)
            self.stopPump()
        }
    }

    /// Fetches a Discord token from the SYNK server and connects with it.
    private func connect() {
        guard linked, !online, !connecting else { return }
        connecting = true
        Task { @MainActor in
            do {
                let token: Token = try await API.shared.send("discord/token")
                guard self.linked, !token.accessToken.isEmpty else {
                    self.connecting = false
                    return
                }
                self.withString(token.accessToken) { value in
                    Discord_Client_UpdateToken(&self.client, Discord_AuthorizationTokenType_Bearer, value, { result, _ in
                        let ok = DiscordPresence.succeeded(result)
                        MainActor.assumeIsolated { DiscordPresence.shared.tokenSet(ok) }
                    }, { _ in }, nil)
                }
                self.startPump()
            } catch let e as APIError where e.status == 404 {
                self.connecting = false
                self.dropped("Discord is no longer connected. Connect again.")
            } catch {
                // Offline: try again on the next song.
                self.connecting = false
            }
        }
    }

    private func tokenSet(_ ok: Bool) {
        if ok {
            Discord_Client_Connect(&client)
        } else {
            connecting = false
            // A token Discord no longer takes: ask the server for a new one, once.
            if !retried {
                retried = true
                connect()
            }
        }
    }

    private func statusChanged(ready: Bool, failed: Bool) {
        online = ready
        if ready {
            connecting = false
            retried = false
            shownTrack = ""
            readName()
            playerChanged()
        } else if failed {
            // Dropped or refused: the next song fetches a fresh token and reconnects.
            connecting = false
            shownTrack = ""
        }
    }

    private func readName() {
        var user = Discord_UserHandle()
        guard Discord_Client_GetCurrentUserV2(&client, &user) else { return }
        var text = Discord_String()
        Discord_UserHandle_DisplayName(&user, &text)
        let display = Self.take(text)
        Discord_UserHandle_Drop(&user)
        if !display.isEmpty { name = display }
    }

    private func playerChanged() {
        let player = PlayerController.shared
        if !linked {
            // Signed in just now, or linked from another device since we last looked.
            if started, player.isPlaying, Date().timeIntervalSince(lastCheck) > Self.recheck { check() }
            return
        }
        guard let track = player.current, player.isPlaying else {
            if idleSince == nil { idleSince = Date() }
            if online, !shownTrack.isEmpty { Discord_Client_ClearRichPresence(&client) }
            shownTrack = ""
            return
        }
        idleSince = nil
        guard online else { return connect() }
        let start = Int(Date().timeIntervalSince1970 * 1000) - player.positionMs
        // Only resend on a new song or a seek.
        if shownTrack == track.hash, abs(shownStart - start) < 3000 { return }
        shownTrack = track.hash
        shownStart = start
        let duration = track.durationMillis

        var activity = Discord_Activity()
        Discord_Activity_Init(&activity)
        Discord_Activity_SetType(&activity, Discord_ActivityTypes_Listening)
        withString("SYNK Music") { Discord_Activity_SetName(&activity, $0) }
        var display = Discord_StatusDisplayTypes_State
        Discord_Activity_SetStatusDisplayType(&activity, &display)
        withString(Self.fit(track.displayTitle)) { var s = $0; Discord_Activity_SetDetails(&activity, &s) }
        withString(Self.fit(track.artist.isEmpty ? "SYNK Music" : track.artist)) { var s = $0; Discord_Activity_SetState(&activity, &s) }

        var assets = Discord_ActivityAssets()
        Discord_ActivityAssets_Init(&assets)
        let cover = track.coverUrl
        withString(cover.isEmpty ? "synk_logo" : cover) { var s = $0; Discord_ActivityAssets_SetLargeImage(&assets, &s) }
        withString(Self.fit(track.album.isEmpty ? track.displayTitle : track.album)) { var s = $0; Discord_ActivityAssets_SetLargeText(&assets, &s) }
        Discord_Activity_SetAssets(&activity, &assets)

        var times = Discord_ActivityTimestamps()
        Discord_ActivityTimestamps_Init(&times)
        Discord_ActivityTimestamps_SetStart(&times, UInt64(max(0, start)))
        if duration > 0 { Discord_ActivityTimestamps_SetEnd(&times, UInt64(max(0, start + duration))) }
        Discord_Activity_SetTimestamps(&activity, &times)

        Discord_Client_UpdateRichPresence(&client, &activity, { result, _ in
            // Send it again on the next change rather than leave a stale status.
            if !DiscordPresence.succeeded(result) { MainActor.assumeIsolated { DiscordPresence.shared.shownTrack = "" } }
        }, { _ in }, nil)
        Discord_ActivityTimestamps_Drop(&times)
        Discord_ActivityAssets_Drop(&assets)
        Discord_Activity_Drop(&activity)
    }

    // MARK: SDK plumbing

    private func startPump() {
        guard pump == nil else { return }
        pump = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        Discord_RunCallbacks()
        if online, let idle = idleSince, Date().timeIntervalSince(idle) > Self.idleDisconnect {
            Discord_Client_Disconnect(&client)
            online = false
            connecting = false
            shownTrack = ""
        }
        if !online && !connecting { stopPump() }
    }

    private func stopPump() {
        pump?.invalidate()
        pump = nil
    }

    /// Discord refuses the whole status if a text is under 2 or over 128 characters.
    nonisolated private static func fit(_ text: String) -> String {
        let cut = String(text.prefix(128))
        return cut.count < 2 ? cut + String(repeating: " ", count: 2 - cut.count) : cut
    }

    /// Lends `text` to the SDK for the length of `body`; the SDK copies what it keeps.
    private func withString(_ text: String, _ body: (Discord_String) -> Void) {
        var bytes = Array(text.utf8)
        bytes.withUnsafeMutableBufferPointer { body(Discord_String(ptr: $0.baseAddress, size: $0.count)) }
    }

    /// Copies a string the SDK returned and frees the SDK's copy.
    nonisolated private static func take(_ text: Discord_String) -> String {
        guard let ptr = text.ptr else { return "" }
        let out = String(decoding: UnsafeBufferPointer(start: ptr, count: text.size), as: UTF8.self)
        Discord_Free(ptr)
        return out
    }

    /// Reads a callback's result and releases it.
    nonisolated private static func succeeded(_ result: UnsafeMutablePointer<Discord_ClientResult>?) -> Bool {
        guard let result else { return false }
        let ok = Discord_ClientResult_Successful(result)
        Discord_ClientResult_Drop(result)
        return ok
    }
}
