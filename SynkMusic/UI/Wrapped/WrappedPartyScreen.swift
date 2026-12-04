import SwiftUI
import UIKit

/// The party this phone is in, refreshed every 2 seconds while the screen is open.
@MainActor
final class WrappedPartyModel: ObservableObject {
    let year: Int
    @Published private(set) var party: WrappedParty?
    @Published private(set) var busy = false
    @Published var error: String?
    @Published var code = ""

    init(year: Int) { self.year = year }

    var codeReady: Bool { code.count == 6 }

    func clean(_ raw: String) -> String {
        String(raw.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(6))
    }

    func host() { run { try await API.shared.hostWrappedParty(year: self.year) } }

    func join() {
        guard codeReady else { return }
        let c = code
        run { try await API.shared.joinWrappedParty(c) }
    }

    func start() {
        guard let c = party?.code else { return }
        run { try await API.shared.startWrappedParty(c) }
    }

    func next() {
        guard let c = party?.code else { return }
        run { try await API.shared.nextWrappedRound(c) }
    }

    func leave() {
        guard let c = party?.code else { return }
        party = nil
        Task { await API.shared.leaveWrappedParty(c) }
    }

    func reset() {
        party = nil
        error = nil
    }

    func poll() async {
        guard let c = party?.code else { return }
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if Task.isCancelled { return }
            if let p = try? await API.shared.wrappedParty(c), p.code == party?.code { party = p }
        }
    }

    private func run(_ call: @escaping () async throws -> WrappedParty) {
        guard !busy else { return }
        busy = true
        error = nil
        Task {
            do {
                party = try await call()
            } catch {
                self.error = (error as? APIError)?.message ?? API.friendly(0)
            }
            busy = false
        }
    }
}

/// Wrapped Party: host or join, the lobby, the rounds and the winner.
struct WrappedPartyScreen: View {
    @StateObject private var model: WrappedPartyModel
    let onClose: () -> Void

    init(year: Int, onClose: @escaping () -> Void) {
        _model = StateObject(wrappedValue: WrappedPartyModel(year: year))
        self.onClose = onClose
    }

    var body: some View {
        ZStack {
            WrappedTheme.ground.ignoresSafeArea()
            WrappedBackground(kind: .ripple(.ripple)).ignoresSafeArea().allowsHitTesting(false)
            VStack(spacing: 0) {
                WrappedPartyBar(inParty: model.party != nil && model.party?.isFinished == false,
                                close: onClose,
                                leave: {
                                    model.leave()
                                    onClose()
                                })
                    .padding(.horizontal, 12)
                    .padding(.top, 6)
                content
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .foregroundStyle(Color.white)
        }
        .environment(\.wrappedInk, WrappedTheme.ripple.headline)
        .task(id: model.party?.code) { await model.poll() }
    }

    @ViewBuilder private var content: some View {
        if let p = model.party {
            if p.isFinished {
                WrappedPartyResults(party: p, busy: model.busy, again: { model.host() }, done: onClose)
            } else if p.isLobby {
                WrappedPartyLobby(party: p, busy: model.busy, error: model.error, start: { model.start() })
            } else {
                WrappedPartyRoundView(party: p, busy: model.busy, next: { model.next() })
            }
        } else {
            WrappedPartyStart(model: model)
        }
    }
}

private struct WrappedPartyBar: View {
    let inParty: Bool
    let close: () -> Void
    let leave: () -> Void

    var body: some View {
        HStack {
            Button(action: close) {
                SynkIcon(SynkIcons.arrowLeft, size: 22, tint: Color.white, stroke: 2)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel("Close")
            Spacer(minLength: 0)
            if inParty {
                Button(action: leave) {
                    Text("Leave")
                        .font(sans: 15, 700)
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 16)
                        .frame(height: 36)
                        .background(Capsule().fill(Color.white.opacity(0.14)))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                }
                .buttonStyle(PressStyle())
            }
        }
    }
}

private struct WrappedPillButton: View {
    let title: String
    var filled = true
    var busy = false
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if busy { ProgressView().tint(filled ? Color.black : Color.white) }
                Text(verbatim: title)
            }
            .font(sans: 17, 700)
            .foregroundStyle(filled ? Color.black : Color.white)
            .frame(maxWidth: 320)
            .frame(height: 54)
            .background(Capsule().fill(filled ? Color.white : Color.white.opacity(0.12)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(filled ? 0 : 0.3), lineWidth: 1))
            .contentShape(Capsule())
            .opacity(enabled ? 1 : 0.45)
        }
        .buttonStyle(PressStyle())
        .disabled(!enabled || busy)
    }
}

private struct WrappedPartyError: View {
    let text: String?

    var body: some View {
        if let text {
            Text(verbatim: text)
                .font(sans: 14, 600)
                .foregroundStyle(Theme.danger)
                .multilineTextAlignment(.center)
        }
    }
}

/// A round photo with the first letter behind it.
struct WrappedAvatar: View {
    let name: String
    let url: String
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle().fill(Color.white.opacity(0.16))
            Text(verbatim: String(name.prefix(1)).uppercased())
                .font(display: size * 0.42, 800)
                .foregroundStyle(Color.white)
            if !url.isEmpty { WrappedArt(url: url, radius: 0, round: true) }
        }
        .frame(width: size, height: size)
        .overlay(Circle().strokeBorder(Color.white.opacity(0.3), lineWidth: 1))
    }
}

// MARK: start

private struct WrappedPartyStart: View {
    @ObservedObject var model: WrappedPartyModel
    @State private var joining = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            Text("Wrapped Party").wrappedHeadline(48, lines: 2).wrappedIn(0)
            Text(verbatim: "Challenge your friends and see how your \(model.year) listening compares.")
                .wrappedCopy(19)
                .padding(.top, 14)
                .wrappedIn(0.15)
            Spacer(minLength: 0)
            VStack(spacing: 12) {
                if joining {
                    TextField("", text: Binding(get: { model.code }, set: { model.code = model.clean($0) }),
                              prompt: Text("ABC123").foregroundColor(Color.white.opacity(0.3)))
                        .font(SynkFont.display(30, 800))
                        .tracking(6)
                        .multilineTextAlignment(.center)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .keyboardType(.asciiCapable)
                        .submitLabel(.join)
                        .focused($focused)
                        .onSubmit { model.join() }
                        .frame(height: 64)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.1)))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.25), lineWidth: 1))
                        .frame(maxWidth: 320)
                    WrappedPillButton(title: "Join", busy: model.busy, enabled: model.codeReady) { model.join() }
                } else {
                    WrappedPillButton(title: "Host a party", busy: model.busy) { model.host() }
                    WrappedPillButton(title: "Join with a code", filled: false) {
                        joining = true
                        focused = true
                    }
                }
                WrappedPartyError(text: model.error)
            }
            .padding(.bottom, 24)
        }
    }
}

// MARK: lobby

private struct WrappedPartyLobby: View {
    let party: WrappedParty
    let busy: Bool
    let error: String?
    let start: () -> Void
    @State private var copied = false

    var body: some View {
        VStack(spacing: 0) {
            Text("Your party code").wrappedCopy(17, weight: 700).padding(.top, 12)
            Text(verbatim: party.code)
                .font(display: 60, 800)
                .tracking(8)
                .foregroundStyle(WrappedTheme.neon)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .textSelection(.enabled)
            invite.padding(.top, 14)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 14)], spacing: 18) {
                    ForEach(Array(party.members.enumerated()), id: \.offset) { _, m in
                        VStack(spacing: 6) {
                            WrappedAvatar(name: m.name, url: m.avatar, size: 64)
                            Text(verbatim: m.name).font(sans: 13, 600).foregroundStyle(Color.white).lineLimit(1)
                        }
                        .transition(AnyTransition.scale.combined(with: AnyTransition.opacity))
                    }
                }
                .padding(.vertical, 18)
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: party.members.count)
            }
            .scrollIndicators(.hidden)
            VStack(spacing: 10) {
                if party.isHost {
                    WrappedPillButton(title: "Start", busy: busy, enabled: party.members.count >= 2, action: start)
                    if party.members.count < 2 {
                        Text("You need at least one friend to start.").wrappedCopy(14, weight: 600)
                    }
                } else {
                    Text("Waiting for the host to start").wrappedCopy(17, weight: 700)
                }
                WrappedPartyError(text: error)
            }
            .padding(.bottom, 24)
        }
    }

    @ViewBuilder private var invite: some View {
        HStack(spacing: 10) {
            if let link = party.link.flatMap({ URL(string: $0) }) {
                ShareLink(item: link, message: Text(verbatim: "Join my SYNK Wrapped Party with code \(party.code)")) {
                    label("Invite friends", icon: "square.and.arrow.up", filled: true)
                }
                .buttonStyle(PressStyle())
            } else {
                ShareLink(item: "Join my SYNK Wrapped Party with code \(party.code)") {
                    label("Invite friends", icon: "square.and.arrow.up", filled: true)
                }
                .buttonStyle(PressStyle())
            }
            Button {
                UIPasteboard.general.string = party.link ?? party.code
                copied = true
            } label: {
                label(copied ? "Copied" : "Copy", icon: copied ? "checkmark" : "doc.on.doc", filled: false)
            }
            .buttonStyle(PressStyle())
        }
    }

    private func label(_ text: String, icon: String, filled: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).font(.system(size: 14, weight: .bold))
            Text(verbatim: text).font(sans: 15, 700)
        }
        .foregroundStyle(filled ? Color.black : Color.white)
        .padding(.horizontal, 18)
        .frame(height: 44)
        .background(Capsule().fill(filled ? Color.white : Color.white.opacity(0.14)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(filled ? 0 : 0.25), lineWidth: 1))
    }
}

// MARK: rounds

private struct WrappedPartyRoundView: View {
    let party: WrappedParty
    let busy: Bool
    let next: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if let r = party.current {
                WrappedPartyRoundCard(round: r, party: party)
                    .id("\(party.round)-\(r.key)")
                    .transition(AnyTransition.opacity.combined(with: AnyTransition.offset(y: 20)))
            }
            Spacer(minLength: 0)
            Group {
                if party.isHost {
                    WrappedPillButton(title: party.isLastRound ? "See the results" : "Next round", busy: busy, action: next)
                } else {
                    Text("Waiting for the host").wrappedCopy(17, weight: 700)
                }
            }
            .padding(.bottom, 24)
        }
        .animation(.easeInOut(duration: 0.35), value: party.round)
    }
}

/// A round's title, the 0 to 100% count while it is "calculating", then the bars.
private struct WrappedPartyRoundCard: View {
    let round: WrappedPartyRound
    let party: WrappedParty
    @State private var shownAt = Date()
    @State private var counted = false

    var body: some View {
        VStack(spacing: 0) {
            Text(verbatim: "Round \(party.round + 1) of \(max(party.total, party.round + 1))")
                .wrappedCopy(15, weight: 700)
                .padding(.top, 16)
            Text(verbatim: round.title)
                .wrappedHeadline(40, lines: 3)
                .padding(.top, 8)
            TimelineView(.animation(minimumInterval: nil, paused: counted)) { ctx in
                let p = counted ? 1 : min(1, ctx.date.timeIntervalSince(shownAt) / 2)
                if p < 1 {
                    VStack(spacing: 4) {
                        Text(verbatim: "\(Int((p * 100).rounded()))%")
                            .monospacedDigit()
                            .font(display: 96, 800)
                            .foregroundStyle(WrappedTheme.neon)
                            .lineLimit(1)
                        Text("calculating").wrappedCopy(16, weight: 700)
                    }
                    .frame(maxHeight: .infinity)
                } else {
                    WrappedPartyBars(round: round, party: party)
                        .padding(.top, 26)
                        .transition(AnyTransition.opacity)
                }
            }
        }
        .task {
            try? await Task.sleep(nanoseconds: 2_050_000_000)
            counted = true
        }
    }
}

private struct WrappedPartyBars: View {
    let round: WrappedPartyRound
    let party: WrappedParty
    @State private var grown = false

    var body: some View {
        let results = round.results.sorted { $0.value > $1.value }
        let top = max(results.first?.value ?? 1, 0.0001)
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(results.enumerated()), id: \.offset) { i, r in
                let m = party.member(r.memberId)
                let win = r.memberId == round.winnerId || (round.winnerId == nil && i == 0)
                HStack(spacing: 12) {
                    WrappedAvatar(name: m?.name ?? "", url: m?.avatar ?? "", size: 40)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(verbatim: m?.name ?? "Someone").font(sans: 15, 700).foregroundStyle(Color.white).lineLimit(1)
                            Spacer(minLength: 6)
                            Text(verbatim: r.label).font(sans: 13, 600).foregroundStyle(Color.white.opacity(0.75)).lineLimit(1)
                        }
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.14))
                                Capsule()
                                    .fill(win ? WrappedTheme.neon : Color.white.opacity(0.75))
                                    .frame(width: g.size.width * CGFloat(grown ? max(0.02, r.value / top) : 0))
                            }
                        }
                        .frame(height: 10)
                    }
                }
            }
            if let line = round.line {
                Text(verbatim: line).wrappedCopy(17, weight: 600).frame(maxWidth: .infinity).padding(.top, 8)
            }
        }
        .onAppear { withAnimation(.spring(response: 0.8, dampingFraction: 0.85).delay(0.1)) { grown = true } }
    }
}

// MARK: results

private struct WrappedPartyResults: View {
    let party: WrappedParty
    let busy: Bool
    let again: () -> Void
    let done: () -> Void

    private var standings: [(WrappedPartyMember, Int)] {
        if party.standings.isEmpty {
            let tally: [(WrappedPartyMember, Int)] = party.members.map { m in (m, party.rounds.filter { $0.winnerId == m.id }.count) }
            return tally.sorted { $0.1 > $1.1 }
        }
        return party.standings.compactMap { s -> (WrappedPartyMember, Int)? in
            guard let m = party.member(s.memberId) else { return nil }
            return (m, s.wins)
        }
    }

    var body: some View {
        let standings = self.standings
        VStack(spacing: 0) {
            Text("And the winner is").wrappedCopy(20, weight: 700).padding(.top, 20).wrappedIn(0)
            if let w = standings.first {
                ZStack {
                    WrappedSparkles(tint: WrappedTheme.neon).frame(width: 220, height: 200)
                    WrappedAvatar(name: w.0.name, url: w.0.avatar, size: 132)
                        .shadow(color: WrappedTheme.neon.opacity(0.5), radius: 30)
                }
                .padding(.top, 10)
                .wrappedIn(0.2, y: 0, scale: 0.5)
                Text(verbatim: w.0.name).wrappedHeadline(44, lines: 1).wrappedIn(0.4)
            }
            VStack(spacing: 10) {
                ForEach(Array(standings.enumerated()), id: \.offset) { i, s in
                    HStack(spacing: 12) {
                        Text(verbatim: String(i + 1)).font(display: 20, 800).foregroundStyle(WrappedTheme.ripple.headline).frame(width: 24)
                        WrappedAvatar(name: s.0.name, url: s.0.avatar, size: 34)
                        Text(verbatim: s.0.name).font(sans: 16, 700).foregroundStyle(Color.white).lineLimit(1)
                        Spacer(minLength: 6)
                        Text(verbatim: s.1 == 1 ? "1 win" : "\(s.1) wins").font(sans: 15, 700).foregroundStyle(Color.white.opacity(0.8))
                    }
                    .wrappedIn(0.6 + Double(i) * 0.08, y: 10)
                }
            }
            .padding(.top, 22)
            Spacer(minLength: 0)
            VStack(spacing: 10) {
                if party.isHost {
                    WrappedPillButton(title: "Play again", busy: busy, action: again)
                }
                WrappedPillButton(title: "Done", filled: !party.isHost, action: done)
            }
            .padding(.bottom, 24)
        }
    }
}
