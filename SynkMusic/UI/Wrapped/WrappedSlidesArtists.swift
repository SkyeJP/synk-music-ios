import SwiftUI

private func n(_ v: Int) -> String { WrappedFormat.n(v) }

// MARK: foil card pieces

/// A trading card: a moving holographic rainbow border around a dark face.
struct WrappedFoilShell<Content: View>: View {
    let width: CGFloat
    let height: CGFloat
    @ViewBuilder var content: () -> Content

    var body: some View {
        let outer = RoundedRectangle(cornerRadius: width * 0.07, style: .continuous)
        let inner = RoundedRectangle(cornerRadius: width * 0.05, style: .continuous)
        ZStack {
            WrappedHolo().clipShape(outer)
            inner
                .fill(LinearGradient(colors: [Color(hex: 0x2B1766), Color(hex: 0x120A2E)], startPoint: .top, endPoint: .bottom))
                .padding(width * 0.03)
            WrappedHolo(speed: 25)
                .opacity(0.1)
                .clipShape(inner)
                .padding(width * 0.03)
            content()
                .padding(width * 0.03)
        }
        .frame(width: width, height: height)
        .shadow(color: Color.black.opacity(0.5), radius: 24, y: 14)
    }
}

/// Text running up the side of a card.
private struct WrappedSideText: View {
    let text: String
    let size: CGFloat

    var body: some View {
        Text(verbatim: text)
            .font(sans: size, 800)
            .tracking(size * 0.25)
            .foregroundStyle(Color.white.opacity(0.62))
            .lineLimit(1)
            .fixedSize()
            .rotationEffect(.degrees(-90))
            .frame(width: size * 1.4)
    }
}

/// An artist's foil card; tapping turns it over to the stats on the back.
struct WrappedArtistCard: View {
    let artist: WrappedArtist
    let year: Int
    let flipped: Bool
    let width: CGFloat

    var body: some View {
        let h = width * 1.42
        let angle: Double = flipped ? 180 : 0
        ZStack {
            WrappedFoilShell(width: width, height: h) {
                WrappedCardFront(artist: artist, year: year, width: width)
            }
            .modifier(WrappedCardSide(angle: angle, back: false))
            WrappedFoilShell(width: width, height: h) {
                WrappedCardBack(artist: artist, width: width)
            }
            .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            .modifier(WrappedCardSide(angle: angle, back: true))
        }
        .frame(width: width, height: h)
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
        .accessibilityElement(children: .combine)
    }
}

/// Shows the front for the first half of the turn and the back for the second.
private struct WrappedCardSide: ViewModifier, Animatable {
    var angle: Double
    let back: Bool

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        content.opacity((angle > 90) == back ? 1 : 0)
    }
}

private struct WrappedCardFront: View {
    let artist: WrappedArtist
    let year: Int
    let width: CGFloat

    var body: some View {
        let side = width * 0.12
        VStack(spacing: 0) {
            Text(verbatim: "#\(artist.rank)")
                .font(display: width * 0.13, 800)
                .foregroundStyle(WrappedTheme.violet.headline)
            WrappedArt(url: artist.image, radius: 0, round: true)
                .frame(width: width * 0.5, height: width * 0.5)
                .overlay(Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 2))
                .padding(.top, width * 0.03)
            Text(verbatim: artist.name.uppercased())
                .font(display: width * 0.13, 800)
                .tracking(-width * 0.006)
                .foregroundStyle(Color.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.45)
                .scaleEffect(x: 0.88, y: 1)
                .padding(.top, width * 0.05)
            Spacer(minLength: 0)
            HStack(alignment: .top, spacing: width * 0.06) {
                if let f = artist.fanRatio {
                    WrappedCardStat(label: "Fan level", value: "\(WrappedFormat.ratio(f))x", width: width)
                }
                if let r = artist.synkRank {
                    WrappedCardStat(label: "SYNK rank", value: "#\(r.rank) of \(n(r.of))", width: width)
                }
            }
        }
        .padding(.horizontal, side)
        .padding(.vertical, width * 0.07)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .leading) {
            WrappedSideText(text: "\(year) WRAPPED", size: width * 0.035).padding(.leading, width * 0.025)
        }
        .overlay(alignment: .trailing) {
            WrappedSideText(text: "#\(artist.rank) TOP ARTIST", size: width * 0.035).padding(.trailing, width * 0.025)
        }
    }
}

private struct WrappedCardStat: View {
    let label: String
    let value: String
    let width: CGFloat

    var body: some View {
        VStack(spacing: 2) {
            Text(verbatim: label.uppercased())
                .font(sans: width * 0.036, 800)
                .tracking(1.2)
                .foregroundStyle(Color.white.opacity(0.6))
            Text(verbatim: value)
                .font(display: width * 0.075, 800)
                .foregroundStyle(WrappedTheme.lime)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }
}

private struct WrappedCardBack: View {
    let artist: WrappedArtist
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: artist.name)
                .font(display: width * 0.08, 800)
                .foregroundStyle(WrappedTheme.violet.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.bottom, width * 0.02)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: r.0.uppercased())
                        .font(sans: width * 0.036, 800)
                        .tracking(1.4)
                        .foregroundStyle(Color.white.opacity(0.6))
                    Text(verbatim: r.1)
                        .font(display: width * 0.075, 800)
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .padding(.vertical, width * 0.022)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.14)).frame(height: 1) }
            }
            Spacer(minLength: 0)
        }
        .padding(width * 0.09)
    }

    private var rows: [(String, String)] {
        var r: [(String, String)] = []
        if let d = WrappedFormat.date(artist.firstPlayed) { r.append(("First played", WrappedFormat.uk(d, "d MMM"))) }
        r.append(("Songs played", n(artist.tracks)))
        r.append(("Days listened", n(artist.days)))
        if let p = artist.power { r.append(("Listening power", "\(n(p))/1000")) }
        if let s = artist.topSong { r.append(("Top song", s)) }
        return r
    }
}

// MARK: 26 card pack

/// The foil pack: "Your Top {n} Artists", crimped ends and the year down the side.
private struct WrappedCardPack: View {
    let count: Int
    let year: Int
    let width: CGFloat

    var body: some View {
        let h = width * 1.5
        let ink = Color(hex: 0x14082E)
        ZStack {
            WrappedHolo(speed: 30)
            LinearGradient(colors: [Color.white.opacity(0.12), Color.black.opacity(0.28)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 0) {
                WrappedCrimp().frame(height: h * 0.07)
                Spacer(minLength: 0)
                WrappedCrimp().frame(height: h * 0.07)
            }
            VStack(spacing: width * 0.035) {
                Image("SynkLogo")
                    .resizable()
                    .renderingMode(.template)
                    .scaledToFit()
                    .foregroundStyle(ink)
                    .frame(width: width * 0.2, height: width * 0.2)
                Text(verbatim: "Your Top \(count) Artists")
                    .font(display: width * 0.13, 800)
                    .tracking(-width * 0.005)
                    .foregroundStyle(ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.6)
                Text("Trading card pack")
                    .font(sans: width * 0.055, 800)
                    .tracking(1)
                    .foregroundStyle(ink.opacity(0.75))
                Text(verbatim: "#1-\(count)")
                    .font(display: width * 0.07, 800)
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, width * 0.05)
                    .padding(.vertical, width * 0.015)
                    .background(Capsule().fill(ink))
            }
            .padding(.horizontal, width * 0.15)
            Text(verbatim: "\(year) WRAPPED")
                .font(sans: width * 0.045, 800)
                .tracking(width * 0.012)
                .foregroundStyle(ink.opacity(0.7))
                .fixedSize()
                .rotationEffect(.degrees(-90))
                .frame(width: width * 0.07)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, width * 0.02)
        }
        .frame(width: width, height: h)
        .clipShape(WrappedPackShape())
    }
}

/// The ridged strip where a foil pack is sealed.
private struct WrappedCrimp: View {
    var body: some View {
        Canvas { ctx, size in
            var ridges = Path()
            var x: CGFloat = 2
            while x < size.width {
                ridges.move(to: CGPoint(x: x, y: 0))
                ridges.addLine(to: CGPoint(x: x, y: size.height))
                x += 5
            }
            ctx.stroke(ridges, with: .color(Color.black.opacity(0.18)), lineWidth: 1.5)
            ctx.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: size.height)), with: .color(Color.white.opacity(0.12)))
        }
    }
}

/// A rectangle with saw-tooth top and bottom edges.
private struct WrappedPackShape: Shape {
    func path(in r: CGRect) -> Path {
        let teeth = 18
        let d: CGFloat = 5
        let step = r.width / CGFloat(teeth)
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + d))
        for i in 0..<teeth {
            p.addLine(to: CGPoint(x: r.minX + step * (CGFloat(i) + 0.5), y: r.minY))
            p.addLine(to: CGPoint(x: r.minX + step * CGFloat(i + 1), y: r.minY + d))
        }
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - d))
        for i in 0..<teeth {
            p.addLine(to: CGPoint(x: r.maxX - step * (CGFloat(i) + 0.5), y: r.maxY))
            p.addLine(to: CGPoint(x: r.maxX - step * CGFloat(i + 1), y: r.maxY - d))
        }
        p.closeSubpath()
        return p
    }
}

/// One side of the tear across the top of the pack.
private struct WrappedTearShape: Shape {
    let top: Bool
    let at: CGFloat

    func path(in r: CGRect) -> Path {
        let y0 = r.minY + r.height * at
        let edge: [CGPoint] = (0...16).map { i in
            let jag: CGFloat = (i % 2 == 0 ? -4 : 4) + (i % 3 == 0 ? 3 : 0)
            return CGPoint(x: r.minX + r.width * CGFloat(i) / 16, y: y0 + jag)
        }
        var p = Path()
        if top {
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
            for pt in edge.reversed() { p.addLine(to: pt) }
        } else {
            p.addLines(edge)
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        }
        p.closeSubpath()
        return p
    }
}

struct WrappedCardPackSlide: View {
    @ObservedObject var model: WrappedStoryModel
    let size: CGSize
    @State private var pull: CGFloat = 0
    @State private var torn = false

    var body: some View {
        let count = min(5, model.data.topArtists.count)
        let w = min(size.width * 0.64, size.height * 0.42)
        WrappedColumn(spacing: 0) {
            ZStack {
                WrappedCardPack(count: count, year: model.data.year, width: w)
                    .clipShape(WrappedTearShape(top: false, at: 0.16))
                WrappedCardPack(count: count, year: model.data.year, width: w)
                    .clipShape(WrappedTearShape(top: true, at: 0.16))
                    .rotationEffect(.degrees(torn ? 30 : Double(pull) * 14), anchor: .bottomLeading)
                    .offset(x: torn ? w * 1.5 : pull * 36, y: torn ? -w * 0.6 : -pull * 6)
                    .opacity(torn ? 0 : 1)
            }
            .shadow(color: Color.black.opacity(0.5), radius: 26, y: 16)
            .wrappedIn(0, y: 40, scale: 0.9)
            .contentShape(Rectangle())
            .onTapGesture { rip() }
            .gesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { v in pull = max(0, min(1, abs(v.translation.width) / w)) }
                    .onEnded { v in
                        if abs(v.translation.width) > 50 {
                            rip()
                        } else {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { pull = 0 }
                        }
                    }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "Your Top \(count) Artists, trading card pack"))
            .accessibilityHint("Opens the pack")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { rip() }
            Text("Swipe to rip open")
                .wrappedCopy(18, weight: 700)
                .padding(.top, 30)
                .opacity(torn ? 0 : 1)
                .allowsHitTesting(false)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: torn)
    }

    private func rip() {
        guard !torn else { return }
        withAnimation(.easeOut(duration: 0.55)) { torn = true }
        model.ripped = true
        Task {
            try? await Task.sleep(nanoseconds: 750_000_000)
            model.next()
        }
    }
}

// MARK: 27 artist cards

/// One card at a time from the lowest rank up; tap to flip, swipe for the next.
struct WrappedArtistCardsSlide: View {
    @ObservedObject var model: WrappedStoryModel
    let size: CGSize
    @State private var drag: CGSize = .zero

    var body: some View {
        let cards = model.cards
        let i = min(max(0, model.card), max(0, cards.count - 1))
        let w = min(size.width * 0.78, max(120, (size.height - 150) / 1.42))
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ZStack {
                if cards.indices.contains(i) {
                    WrappedArtistCard(artist: cards[i], year: model.data.year, flipped: model.flipped, width: w)
                        .offset(drag)
                        .rotationEffect(.degrees(Double(drag.width / 18)))
                        .id(i)
                        .transition(AnyTransition.asymmetric(
                            insertion: AnyTransition.scale(scale: 0.86).combined(with: AnyTransition.opacity),
                            removal: AnyTransition.offset(x: size.width * 1.3, y: -40).combined(with: AnyTransition.opacity)
                        ))
                        .onTapGesture {
                            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { model.flipped.toggle() }
                        }
                        .gesture(
                            DragGesture(minimumDistance: 12)
                                .onChanged { v in drag = v.translation }
                                .onEnded { v in
                                    if abs(v.translation.width) > 80 {
                                        advance()
                                    } else {
                                        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { drag = .zero }
                                    }
                                }
                        )
                        .accessibilityAddTraits(.isButton)
                        .accessibilityHint("Turns the card over")
                }
            }
            .frame(width: size.width, height: w * 1.42)
            VStack(spacing: 4) {
                Text("Tap to flip")
                Text("Swipe right for next")
            }
            .wrappedCopy(15, weight: 600)
            .padding(.top, 16)
            .allowsHitTesting(false)
            Spacer(minLength: 0)
            Button { advance() } label: {
                Text(verbatim: i >= cards.count - 1 ? "Continue" : "Next card")
                    .font(sans: 16, 700)
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, 30)
                    .frame(height: 50)
                    .background(Capsule().fill(Color.white))
            }
            .buttonStyle(PressStyle())
            .padding(.bottom, 4)
        }
        .sensoryFeedback(.selection, trigger: model.flipped)
    }

    private func advance() {
        if model.card >= model.cards.count - 1 {
            model.next()
            return
        }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
            model.flipped = false
            model.card += 1
            drag = .zero
        }
    }
}

// MARK: 28 and 29

struct WrappedTopArtistSlide: View {
    let artist: WrappedArtist
    let year: Int
    let size: CGSize
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        let w = min(size.width * 0.62, max(120, (size.height - 190) / 1.42))
        WrappedColumn(spacing: 0) {
            Text("Your top artist").wrappedHeadline(38, lines: 1).wrappedIn(0)
            ZStack {
                WrappedSparkles(tint: ink)
                    .frame(width: w * 1.45, height: w * 1.42 * 1.15)
                WrappedArtistCard(artist: artist, year: year, flipped: false, width: w)
                    .wrappedIn(0.1, y: 0, scale: 0.7)
            }
            .padding(.vertical, 12)
            Text(verbatim: line).wrappedCopy(19, weight: 600).wrappedIn(0.5)
        }
    }

    private var line: String {
        let start = "You spent \(n(artist.minutes)) minutes with them"
        if let f = artist.fanRatio { return start + ", \(WrappedFormat.ratio(f))x more than their average listener." }
        return start + "."
    }
}

struct WrappedTopArtistsSlide: View {
    let artists: [WrappedArtist]
    let year: Int
    let size: CGSize

    var body: some View {
        let list = Array(artists.prefix(5))
        let w = min(size.width * 0.27, size.height * 0.15)
        let mid = Double(list.count - 1) / 2
        WrappedColumn(spacing: 0) {
            Text("Your top artists").wrappedHeadline(40, lines: 2).wrappedIn(0)
            ZStack {
                ForEach(Array(list.enumerated().reversed()), id: \.offset) { i, a in
                    let k = Double(WrappedFan.slot(i, count: list.count)) - mid
                    WrappedMiniCard(artist: a, width: w)
                        .scaleEffect(i == 0 ? 1.3 : 1)
                        .rotationEffect(.degrees(k * 10))
                        .offset(x: CGFloat(k) * w * 0.62, y: CGFloat(abs(k)) * w * 0.14)
                        .zIndex(Double(10 - i))
                        .wrappedIn(0.1 + Double(i) * 0.08, y: 50, scale: 0.8)
                }
            }
            .frame(height: w * 1.42 * 1.4)
            .padding(.vertical, 14)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(list.enumerated()), id: \.offset) { _, a in
                    WrappedNumberedLine(rank: a.rank, title: a.name, subtitle: "")
                }
            }
        }
    }
}

private struct WrappedMiniCard: View {
    let artist: WrappedArtist
    let width: CGFloat

    var body: some View {
        WrappedFoilShell(width: width, height: width * 1.42) {
            VStack(spacing: width * 0.06) {
                WrappedArt(url: artist.image, radius: 0, round: true)
                    .frame(width: width * 0.66, height: width * 0.66)
                Text(verbatim: artist.name.uppercased())
                    .font(display: width * 0.12, 800)
                    .foregroundStyle(Color.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
            }
            .padding(width * 0.08)
        }
    }
}
