import SwiftUI

private func n(_ v: Int) -> String { WrappedFormat.n(v) }

// MARK: 31 to 33 audio twin

struct WrappedTwinSlide: View {
    let twin: WrappedTwin
    let size: CGSize

    var body: some View {
        let icon = min(size.width * 0.4, size.height * 0.22)
        WrappedColumn(spacing: 0) {
            WrappedTwinIcon(colors: WrappedTheme.mint.shapes, size: icon)
                .frame(width: icon * 1.6, height: icon * 1.6)
                .wrappedIn(0, y: 0, scale: 0.6)
            Text("Your audio twin is another SYNK listener")
                .wrappedHeadline(32)
                .padding(.top, 8)
                .wrappedIn(0.15)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 16, alignment: .top), GridItem(.flexible(), spacing: 16, alignment: .top)],
                      alignment: .leading, spacing: 18) {
                ForEach(Array(facts.enumerated()), id: \.offset) { i, f in
                    WrappedFact(label: f.0, value: f.1)
                        .wrappedIn(0.35 + Double(i) * 0.1, y: 14)
                }
            }
            .padding(.top, 26)
        }
    }

    private var facts: [(String, String)] {
        var out: [(String, String)] = []
        if let a = twin.age { out.append(("Listening age", String(a))) }
        if let g = twin.topGenre { out.append(("Top genre", g)) }
        if let l = twin.listensAt { out.append(("Usually listens", l)) }
        if let j = twin.joined { out.append(("Joined SYNK", j)) }
        return out
    }
}

/// A small label over a big value.
struct WrappedFact: View {
    let label: String
    let value: String
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(verbatim: label).font(sans: 14, 600).foregroundStyle(Color.white.opacity(0.75))
            Text(verbatim: value)
                .font(display: 24, 800)
                .tracking(-0.6)
                .foregroundStyle(ink)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct WrappedTwinConnectedSlide: View {
    let twin: WrappedTwin
    let step: Int

    var body: some View {
        WrappedColumn(spacing: 0) {
            Text("How you're connected").wrappedHeadline(40, lines: 2).wrappedIn(0)
            VStack(spacing: 16) {
                ForEach(Array(lines.enumerated()), id: \.offset) { i, l in
                    Text(verbatim: l)
                        .wrappedCopy(i == lines.count - 1 ? 24 : 20, weight: i == lines.count - 1 ? 800 : 600)
                        .wrappedThen(step, 1, delay: Double(i) * 0.35)
                }
            }
            .padding(.top, 26)
        }
    }

    private var lines: [String] {
        var out: [String] = []
        if twin.bridge.count >= 2 { out.append("You both hop from \(twin.bridge[0]) to \(twin.bridge[1]).") }
        if let g = twin.sharedGenre { out.append("You share \(g) as a top genre.") }
        if let s = twin.sharedSong, !s.name.isEmpty {
            let song = s.artist.isEmpty ? s.name : "\(s.name) by \(s.artist)"
            out.append(s.plays > 0 ? "And you each played \(song) more than \(n(s.plays)) times." : "And you each played \(song).")
        }
        out.append("Parallel lives.")
        return out
    }
}

struct WrappedTwinPickSlide: View {
    @ObservedObject var model: WrappedStoryModel
    let pick: WrappedSongRef
    let step: Int
    let size: CGSize

    var body: some View {
        let side = min(size.width * 0.66, size.height * 0.36)
        WrappedColumn(spacing: 0) {
            Text("From your twin's library").wrappedHeadline(34, lines: 2).wrappedIn(0).allowsHitTesting(false)
            WrappedArt(url: pick.cover, radius: 8)
                .frame(width: side, height: side)
                .wrappedShadow()
                .padding(.top, 20)
                .wrappedIn(0.1, y: 30, scale: 0.85)
                .allowsHitTesting(false)
            Text(verbatim: pick.name).wrappedHeadline(30, lines: 2).padding(.top, 18).allowsHitTesting(false)
            if !pick.artist.isEmpty {
                Text(verbatim: pick.artist).wrappedCopy(18, weight: 600).padding(.top, 2).allowsHitTesting(false)
            }
            VStack(spacing: 16) {
                Text(verbatim: line).wrappedCopy(17).allowsHitTesting(false)
                if pick.id != nil {
                    WrappedSaveButton(state: model.like, idle: "Add to Liked Songs", done: "Added") { model.likePick() }
                }
            }
            .padding(.top, 14)
            .wrappedThen(step)
        }
    }

    private var line: String {
        pick.plays > 0 ? "They've played it \(n(pick.plays)) times. We think you might like it too." : "We think you might like it too."
    }
}

// MARK: 35 time machine years

struct WrappedYearSlide: View {
    @ObservedObject var model: WrappedStoryModel
    let index: Int
    let size: CGSize
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        let years = model.data.pastYears
        let y = years[wrappedSafe: index]
        let side = min(size.width * 0.56, size.height * 0.32)
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            if let y {
                VStack(spacing: 0) {
                    Text(verbatim: String(y.year))
                        .font(display: 120, 800)
                        .tracking(-5)
                        .foregroundStyle(ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .wrappedIn(0, y: 30)
                    WrappedArt(url: y.picture, radius: 8, round: !y.isAlbum)
                        .frame(width: side, height: side)
                        .wrappedShadow()
                        .padding(.top, 8)
                        .wrappedIn(0.15, y: 0, scale: 0.8)
                    Text(verbatim: line(y))
                        .wrappedCopy(19, weight: 600)
                        .padding(.top, 22)
                        .wrappedIn(0.35)
                }
                .allowsHitTesting(false)
            }
            Spacer(minLength: 0)
            WrappedYearChips(years: years.map { $0.year }, current: index) { i in model.go(WrappedSlide.year(i)) }
                .padding(.bottom, 2)
        }
    }

    private func line(_ y: WrappedPastYear) -> String {
        if !y.line.isEmpty { return y.line }
        return y.plays > 0 ? "\(y.artist), \(n(y.plays)) plays." : y.artist
    }
}

/// Every past year as a chip, the one showing highlighted; tapping jumps to it.
private struct WrappedYearChips: View {
    let years: [Int]
    let current: Int
    let pick: (Int) -> Void
    @Environment(\.wrappedStill) private var still

    var body: some View {
        if still {
            HStack(spacing: 6) { chips }
                .frame(height: 40)
        } else {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) { chips }
                        .padding(.horizontal, 2)
                }
                .scrollBounceBehavior(.basedOnSize)
                .onAppear { proxy.scrollTo(current, anchor: .center) }
            }
            .frame(height: 40)
        }
    }

    private var chips: some View {
        ForEach(Array(years.enumerated()), id: \.offset) { i, y in
            Button { pick(i) } label: {
                Text(verbatim: String(y))
                    .font(sans: 15, 700)
                    .foregroundStyle(i == current ? Color.black : Color.white)
                    .padding(.horizontal, 16)
                    .frame(height: 36)
                    .background(Capsule().fill(i == current ? Color.white : Color.white.opacity(0.14)))
                    .overlay(Capsule().strokeBorder(Color.white.opacity(i == current ? 0 : 0.22), lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(PressStyle())
            .id(i)
            .accessibilityAddTraits(i == current ? .isSelected : [])
        }
    }
}

// MARK: 36 end

struct WrappedEndSlide: View {
    let year: Int
    let step: Int
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        WrappedColumn(spacing: 0) {
            WrappedMotion { t in
                Text(verbatim: "SYNK \(year)")
                    .font(display: 84, 800)
                    .tracking(-3)
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .scaleEffect(1 + 0.05 * CGFloat(sin(t * 2 * .pi / 1.6)))
                    .shadow(color: ink.opacity(0.5 + 0.3 * sin(t * 2 * .pi / 1.6)), radius: 24)
            }
            .wrappedIn(0, y: 0, scale: 0.7)
            Text("Whew, what a year").wrappedHeadline(36).padding(.top, 26).wrappedThen(step, 1)
            Text("Now go bask in your glory.").wrappedCopy(21).padding(.top, 12).wrappedThen(step, 2)
        }
    }
}

// MARK: 38 party

struct WrappedPartySlide: View {
    @ObservedObject var model: WrappedStoryModel
    let step: Int

    var body: some View {
        WrappedColumn(spacing: 0) {
            Text("Play Wrapped Party").wrappedHeadline(46, lines: 2).wrappedIn(0).allowsHitTesting(false)
            VStack(spacing: 28) {
                Text(verbatim: "Bring your friends together and see how your \(model.data.year) listening compares.")
                    .wrappedCopy(20)
                    .allowsHitTesting(false)
                Button { model.startParty() } label: {
                    Text("Start a party")
                        .font(sans: 17, 700)
                        .foregroundStyle(Color.black)
                        .padding(.horizontal, 32)
                        .frame(height: 54)
                        .background(Capsule().fill(Color.white))
                        .contentShape(Capsule())
                }
                .buttonStyle(PressStyle())
            }
            .padding(.top, 20)
            .wrappedThen(step)
        }
    }
}
