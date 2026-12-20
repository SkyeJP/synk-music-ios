import SwiftUI

private struct DiscordLoginStart: Decodable {
    let id: String
    let url: String
    let qr: String
}

/// Settings row that connects Discord, so SYNK can show what you play in your Discord status.
struct DiscordRow: View {
    @State private var username: String?
    @State private var showLogin = false
    @State private var confirmOff = false

    var body: some View {
        Button { if username == nil { showLogin = true } else { confirmOff = true } } label: {
            SettingsCard {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Discord").font(sans: 15, 500).foregroundStyle(Theme.fg)
                        Text(username.map { "Showing what you play as \($0) (best effort)" } ?? "Show what you play in your Discord status, on every device. Discord may sign you out.")
                            .font(sans: 12).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(username == nil ? "Log In" : "Disconnect").font(sans: 13, 600).foregroundStyle(Theme.muted)
                }
            }
        }
        .buttonStyle(.plain)
        .task {
            let o = try? await API.shared.json("discord")
            username = o?["connected"] as? Bool == true ? (o?["username"] as? String ?? "Discord") : nil
        }
        .sheet(isPresented: $showLogin) { DiscordLoginSheet { username = $0 } }
        .confirmationDialog("Disconnect Discord?", isPresented: $confirmOff, titleVisibility: .visible) {
            Button("Disconnect", role: .destructive) {
                Task {
                    try? await API.shared.sendVoid("discord", method: "DELETE")
                    username = nil
                }
            }
        }
    }
}

/// Discord's QR remote-auth flow. The app only displays the QR code and polls
/// for completion; the token never passes through the app.
struct DiscordLoginSheet: View {
    var onDone: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var login: DiscordLoginStart?
    @State private var progress = "pending"
    @State private var username: String?
    @State private var error: String?
    @State private var starting = false

    var body: some View {
        NavigationStack {
            ZStack {
                if starting {
                    ProgressView("Requesting login…")
                } else if let login {
                    VStack(spacing: 16) {
                        if let image = qrImage(login.qr) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 180, height: 180)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        if progress == "failed" {
                            Text(error ?? "Discord refused the login.")
                                .font(sans: 13).foregroundStyle(Theme.fg)
                            Button("Try Again") { Task { await start() } }
                        } else if progress == "scanned" {
                            Text("Confirm the login in Discord as \(username ?? "Discord").")
                                .font(sans: 13).foregroundStyle(Theme.fg)
                        } else {
                            Text("Scan this with the Discord app on your phone, then open You → Settings → Scan QR Code.")
                                .font(sans: 13).foregroundStyle(Theme.fg)
                            if let url = URL(string: login.url) {
                                Link("Open in Discord", destination: url).font(sans: 13, 600)
                            }
                        }
                        Text("SYNK keeps this login encrypted on its server to set your status. Discord does not officially allow it, may ask for a captcha, and may sign the account out. Use a disposable account.")
                            .font(sans: 11).foregroundStyle(Theme.muted)
                    }
                    .padding()
                }
            }
            .navigationTitle("Log In With Discord")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .task(id: login?.id) {
                guard let id = login?.id else { return }
                await poll(id)
            }
            .task { await start() }
        }
    }

    private func qrImage(_ value: String) -> UIImage? {
        let base64 = value.split(separator: ",", maxSplits: 1).last.map(String.init) ?? value
        guard let data = Data(base64Encoded: base64) else { return nil }
        return UIImage(data: data)
    }

    @MainActor private func start() async {
        guard !starting else { return }
        starting = true
        error = nil
        progress = "pending"
        do {
            login = try await API.shared.send("discord/login", method: "POST")
        } catch let e {
            error = e.localizedDescription
            progress = "failed"
        }
        starting = false
    }

    @MainActor private func poll(_ id: String) async {
        while true {
            do { try await Task.sleep(nanoseconds: 2_000_000_000) } catch { return }
            let o = (try? await API.shared.json("discord/login", ["id": id])) ?? [:]
            let status = o["status"] as? String ?? "pending"
            if let user = o["user"] as? [String: Any], let name = user["username"] as? String {
                username = name
            }
            progress = status
            if status == "done" {
                onDone(username ?? "Discord")
                dismiss()
                return
            }
            if status == "failed" {
                error = o["error"] as? String ?? "Discord refused the login."
                return
            }
        }
    }
}
