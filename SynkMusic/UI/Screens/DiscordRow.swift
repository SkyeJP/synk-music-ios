import SwiftUI

/// Settings row that links Discord, so SYNK shows what you play as your Discord status.
struct DiscordRow: View {
    @ObservedObject private var discord = DiscordPresence.shared
    @State private var confirmOff = false

    private var hint: String {
        if discord.linking { return "Waiting for you to approve in your browser. Tap to cancel" }
        if let error = discord.error { return error }
        if discord.linked {
            return discord.name.isEmpty ? "Showing what you play in your Discord status" : "Showing what you play as \(discord.name)"
        }
        return "Show what you play in your Discord status. Connect once for all your devices"
    }

    var body: some View {
        Button {
            if discord.linked { confirmOff = true } else if discord.linking { discord.cancelLink() } else { discord.link() }
        } label: {
            SettingsCard {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Discord").font(sans: 15, 500).foregroundStyle(Theme.fg)
                        Text(hint).font(sans: 12).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(discord.linked ? "Disconnect" : discord.linking ? "Cancel" : "Connect").font(sans: 13, 600).foregroundStyle(Theme.muted)
                }
            }
        }
        .buttonStyle(.plain)
        .task { discord.check() }
        .confirmationDialog("Disconnect Discord?", isPresented: $confirmOff, titleVisibility: .visible) {
            Button("Disconnect", role: .destructive) { discord.unlink() }
        }
    }
}
