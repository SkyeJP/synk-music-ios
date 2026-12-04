import SwiftUI
import UIKit

// MARK: shared pieces

struct WrappedKicker: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(sans: 12, 700)
            .tracking(3)
            .foregroundStyle(Color.white.opacity(0.7))
            .multilineTextAlignment(.center)
    }
}

/// Fades and slides a piece in when its slide appears.
private struct WrappedReveal: ViewModifier {
    let delay: Double
    let x: CGFloat
    let y: CGFloat
    let scale: CGFloat
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .scaleEffect(shown ? 1 : scale)
            .offset(x: shown ? 0 : x, y: shown ? 0 : y)
            .onAppear {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.8).delay(delay)) { shown = true }
            }
    }
}

extension View {
    func wrappedReveal(_ delay: Double = 0, x: CGFloat = 0, y: CGFloat = 18, scale: CGFloat = 1) -> some View {
        modifier(WrappedReveal(delay: delay, x: x, y: y, scale: scale))
    }

    fileprivate func wrappedTitle(_ size: CGFloat) -> some View {
        font(display: size, 800).multilineTextAlignment(.center).lineLimit(3).minimumScaleFactor(0.6)
    }

    fileprivate func wrappedBody(_ size: CGFloat = 18) -> some View {
        font(sans: size, 500).foregroundStyle(Color.white.opacity(0.78)).multilineTextAlignment(.center)
    }

    fileprivate func wrappedNote() -> some View {
        font(sans: 15, 600).foregroundStyle(Color.white.opacity(0.62)).multilineTextAlignment(.center)
    }

    fileprivate func coverShadow() -> some View {
        shadow(color: Color.black.opacity(0.45), radius: 22, y: 12)
    }
}

private func n(_ v: Int) -> String { WrappedFormat.n(v) }

/// A centred column that fills the slide.
private struct SlideColumn<Content: View>: View {
    var spacing: CGFloat = 0
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: spacing) { content() }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: 1 intro

struct WrappedIntroSlide: View {
    let data: WrappedData
    let size: CGSize

    var body: some View {
        let covers = data.topSongs.prefix(4).map { $0.cover }
        let side = min(116, size.width * 0.3)
        let mid = Double(covers.count - 1) / 2
        SlideColumn {
            if !covers.isEmpty {
                ZStack {
                    ForEach(Array(covers.enumerated()), id: \.offset) { i, c in
                        Artwork(url: c, radius: 10)
                            .frame(width: side, height: side)
                            .coverShadow()
                            .rotationEffect(.degrees((Double(i) - mid) * 12))
                            .offset(x: CGFloat(Double(i) - mid) * side * 0.36)
                            .wrappedReveal(0.1 + Double(i) * 0.12, y: 0, scale: 0.4)
                    }
                }
                .frame(height: side * 1.35)
                .padding(.bottom, 34)
            }
            WrappedKicker("SYNK Wrapped")
            Text(String(data.year))
                .font(display: 124, 800)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .wrappedReveal(0.2, y: 24)
            Text(verbatim: "\(data.displayName), this is your year in music.")
                .wrappedBody(19)
                .padding(.top, 6)
                .wrappedReveal(0.45)
        }
    }
}

// MARK: 2 first song

struct WrappedFirstSongSlide: View {
    let song: WrappedFirstSong
    let year: Int
    let size: CGSize

    var body: some View {
        let side = min(240, size.width * 0.66, size.height * 0.38)
        SlideColumn {
            WrappedKicker("Your first song of \(year)")
            Artwork(url: song.song.cover, radius: 12)
                .frame(width: side, height: side)
                .coverShadow()
                .padding(.top, 24)
                .wrappedReveal(0.1, y: 0, scale: 0.8)
            Text(song.song.name).wrappedTitle(30).padding(.top, 24)
            Text(song.song.artist).wrappedBody().lineLimit(2).padding(.top, 4)
            if let w = when {
                Text(w).wrappedNote().padding(.top, 16).wrappedReveal(0.5)
            }
        }
    }

    private var when: String? {
        guard let d = WrappedFormat.date(song.playedAt) else { return nil }
        return "\(WrappedFormat.uk(d, "d MMMM")) at \(WrappedFormat.uk(d, "HH:mm"))"
    }
}

// MARK: 3 minutes

struct WrappedMinutesSlide: View {
    let data: WrappedData
    let clock: StoryClock

    var body: some View {
        TimelineView(.animation) { ctx in
            let p = min(1, clock.elapsed(at: ctx.date) / 2.5)
            let value = Int((Double(data.minutes) * (1 - pow(1 - p, 3))).rounded())
            let share = data.minutes > 0 ? Double(value) / Double(data.minutes) : 1
            let word: String = share < 0.25 ? "Nice" : (share < 0.6 ? "Good going" : "Huge year")
            SlideColumn {
                WrappedKicker("You kept the music going")
                Text(word).wrappedTitle(30).padding(.top, 30)
                Text(n(value))
                    .font(display: 100, 800)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .padding(.top, 4)
                Text("minutes listened").font(sans: 21, 600)
                Text(verbatim: "\(n(data.streams)) plays across \(n(data.uniqueTracks)) songs")
                    .wrappedNote()
                    .padding(.top, 24)
            }
        }
    }
}

// MARK: 4 genres

struct WrappedGenresSlide: View {
    let data: WrappedData

    var body: some View {
        SlideColumn {
            Text(verbatim: "You moved through \(n(data.genreCount)) genres").wrappedTitle(32).wrappedReveal(0)
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(data.topGenres.prefix(5).enumerated()), id: \.offset) { i, g in
                    HStack(spacing: 14) {
                        Text(String(i + 1))
                            .font(display: 26, 800)
                            .foregroundStyle(Color.white.opacity(0.5))
                            .frame(width: 30, alignment: .leading)
                        Text(g.name).font(display: 26, 700).lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .wrappedReveal(0.6 + Double(i) * 0.45, x: 28, y: 0)
                }
            }
            .padding(.top, 32)
        }
    }
}

// MARK: 5 listening age

struct WrappedAgeSlide: View {
    let age: WrappedListeningAge
    let clock: StoryClock

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { ctx in
            let shown = clock.elapsed(at: ctx.date) >= 1.2
            ZStack {
                if shown {
                    SlideColumn {
                        WrappedKicker("Your listening age")
                        Text(String(age.age ?? 0))
                            .font(display: 150, 800)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        if let era = age.era {
                            Text(verbatim: "You kept going back to music from the \(era).").wrappedBody(19)
                        }
                    }
                    .transition(AnyTransition.opacity.combined(with: AnyTransition.scale(scale: 0.9)))
                } else {
                    SlideColumn {
                        Text("How old does your music sound?").wrappedTitle(34)
                    }
                    .transition(AnyTransition.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.45), value: shown)
        }
    }
}

// MARK: 6 songs intro

struct WrappedSongsIntroSlide: View {
    let data: WrappedData

    var body: some View {
        SlideColumn(spacing: 20) {
            Text(verbatim: "\(n(data.uniqueTracks)) songs kept you company").wrappedTitle(36).wrappedReveal(0)
            Text("A few played more than the rest. Here's the countdown.").wrappedBody(19).wrappedReveal(0.6)
        }
    }
}

// MARK: 7 and 8 countdown

struct WrappedCountdownSlide: View {
    let song: WrappedSong
    let size: CGSize

    var body: some View {
        let side = min(220, size.width * 0.58, size.height * 0.34)
        SlideColumn {
            Text(verbatim: "#\(song.rank)")
                .font(display: 96, 800)
                .lineLimit(1)
                .wrappedReveal(0, y: 0, scale: 0.6)
            Artwork(url: song.cover, radius: 12)
                .frame(width: side, height: side)
                .coverShadow()
                .padding(.top, 8)
                .wrappedReveal(0.2, y: 24)
            Text(song.name).wrappedTitle(28).padding(.top, 22)
            Text(song.artist).wrappedBody().lineLimit(2).padding(.top, 4)
            Text(line).wrappedNote().padding(.top, 16).wrappedReveal(0.6)
        }
    }

    private var line: String {
        if song.firstWeekPlays >= 5 { return "You played it \(n(song.firstWeekPlays)) times in its first week." }
        if let m = song.firstMonth { return "\(n(song.plays)) plays since \(m)." }
        return "\(n(song.plays)) plays."
    }
}

struct WrappedTopSongSlide: View {
    let song: WrappedSong
    let size: CGSize

    var body: some View {
        let side = min(280, size.width * 0.74, size.height * 0.44)
        SlideColumn {
            WrappedKicker("Your top song")
            Artwork(url: song.cover, radius: 14)
                .frame(width: side, height: side)
                .coverShadow()
                .padding(.top, 24)
                .wrappedReveal(0.1, y: 0, scale: 0.7)
            Text(song.name).wrappedTitle(32).padding(.top, 24)
            Text(song.artist).wrappedBody().lineLimit(2).padding(.top, 4)
            Text(line).wrappedNote().padding(.top, 16).wrappedReveal(0.6)
        }
    }

    private var line: String {
        if let m = song.firstMonth { return "First played in \(m), then \(n(song.plays)) plays." }
        return "\(n(song.plays)) plays."
    }
}

// MARK: 9 top songs

struct WrappedTopSongsSlide: View {
    let songs: [WrappedSong]
    let canSave: Bool
    let state: WrappedSave
    let onSave: () -> Void

    var body: some View {
        SlideColumn {
            VStack(spacing: 10) {
                WrappedKicker("Your top songs").padding(.bottom, 12)
                ForEach(Array(songs.enumerated()), id: \.offset) { i, s in
                    WrappedRow(rank: s.rank, cover: s.cover, title: s.name, subtitle: s.artist,
                               trailing: "\(n(s.plays)) plays")
                        .wrappedReveal(0.15 + Double(i) * 0.12, x: 28, y: 0)
                }
            }
            .allowsHitTesting(false)
            if canSave {
                Button { onSave() } label: {
                    HStack(spacing: 10) {
                        if state == .saving { ProgressView().tint(Color.black) }
                        Text(label)
                    }
                    .font(sans: 15, 700)
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, 26)
                    .frame(height: 48)
                    .background(Capsule().fill(Color.white))
                }
                .buttonStyle(PressStyle())
                .disabled(state == .saving || state == .saved)
                .padding(.top, 20)
                .wrappedReveal(0.8)
                if let e = failure {
                    Text(e)
                        .font(sans: 13, 500)
                        .foregroundStyle(Color.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.top, 10)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    private var label: String { state == .saved ? "Saved to your library" : "Save as playlist" }

    private var failure: String? {
        if case .failed(let m) = state { return m }
        return nil
    }
}

/// A ranked row on a light panel: rank, cover, title, subtitle and an optional note.
struct WrappedRow: View {
    let rank: Int
    let cover: String
    let title: String
    let subtitle: String
    var trailing: String?
    var round = false

    var body: some View {
        HStack(spacing: 12) {
            Text(String(rank))
                .font(display: 18, 800)
                .foregroundStyle(Color.white.opacity(0.55))
                .frame(width: 22)
            Artwork(url: cover, radius: 8, round: round).frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(sans: 15, 700).lineLimit(1)
                Text(subtitle).font(sans: 13, 500).foregroundStyle(Color.white.opacity(0.6)).lineLimit(1)
            }
            Spacer(minLength: 8)
            if let trailing {
                Text(trailing).font(sans: 12, 600).foregroundStyle(Color.white.opacity(0.55)).lineLimit(1)
            }
        }
        .padding(9)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.white.opacity(0.09)))
    }
}

// MARK: 10 and 11 albums

struct WrappedTopAlbumSlide: View {
    let album: WrappedAlbum
    let size: CGSize

    var body: some View {
        let side = min(250, size.width * 0.66, size.height * 0.4)
        SlideColumn {
            WrappedKicker("Your top album")
            Artwork(url: album.cover, radius: 12)
                .frame(width: side, height: side)
                .coverShadow()
                .padding(.top, 24)
                .wrappedReveal(0.1, y: 30, scale: 0.8)
            Text(album.name).wrappedTitle(28).padding(.top, 24)
            Text(album.artist).wrappedBody().lineLimit(2).padding(.top, 4)
            Text(verbatim: "Played on \(n(album.days)) different days, \(n(album.minutes)) minutes in all.")
                .wrappedNote()
                .padding(.top, 16)
                .wrappedReveal(0.6)
        }
    }
}

struct WrappedTopAlbumsSlide: View {
    let albums: [WrappedAlbum]

    var body: some View {
        SlideColumn {
            VStack(spacing: 10) {
                WrappedKicker("Your top albums").padding(.bottom, 12)
                ForEach(Array(albums.enumerated()), id: \.offset) { i, a in
                    WrappedRow(rank: a.rank, cover: a.cover, title: a.name, subtitle: a.artist)
                        .wrappedReveal(0.15 + Double(i) * 0.12, x: -28, y: 0)
                }
            }
        }
    }
}

// MARK: 12 to 15 artists

struct WrappedArtistsIntroSlide: View {
    let data: WrappedData

    var body: some View {
        SlideColumn(spacing: 20) {
            Text(verbatim: "You listened to \(n(data.uniqueArtists)) artists").wrappedTitle(36).wrappedReveal(0)
            Text(verbatim: "Your top \(min(5, data.topArtists.count)) are in the pack.").wrappedBody(19).wrappedReveal(0.6)
        }
    }
}

/// One card at a time from the lowest rank up to #1; a tap flips it.
struct WrappedArtistCardsSlide: View {
    let artists: [WrappedArtist]
    let size: CGSize
    let tint: Color
    @Binding var card: Int
    @Binding var flipped: Bool
    let onContinue: () -> Void

    var body: some View {
        let w = min(300, size.width * 0.84)
        let h = min(w * 1.34, size.height - 96)
        let i = min(max(0, card), max(0, artists.count - 1))
        SlideColumn(spacing: 24) {
            if artists.indices.contains(i) {
                ZStack {
                    WrappedArtistCard(artist: artists[i], flipped: flipped, tint: tint, width: w, height: h)
                        .id(i)
                        .transition(AnyTransition.asymmetric(
                            insertion: AnyTransition.offset(x: 80).combined(with: AnyTransition.opacity),
                            removal: AnyTransition.offset(x: -80).combined(with: AnyTransition.opacity)
                        ))
                        .onTapGesture {
                            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) { flipped.toggle() }
                        }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityHint("Flips the card")
                }
                .frame(width: w, height: h)
            }
            Button { advance() } label: {
                Text(i >= artists.count - 1 ? "Continue" : "Next card")
                    .font(sans: 16, 700)
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, 30)
                    .frame(height: 48)
                    .background(Capsule().fill(Color.white))
            }
            .buttonStyle(PressStyle())
        }
    }

    private func advance() {
        if card >= artists.count - 1 {
            onContinue()
            return
        }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) {
            flipped = false
            card += 1
        }
    }
}

private struct WrappedArtistCard: View {
    let artist: WrappedArtist
    let flipped: Bool
    let tint: Color
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let angle: Double = flipped ? 180 : 0
        ZStack {
            front.modifier(WrappedFace(angle: angle, back: false))
            back
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .modifier(WrappedFace(angle: angle, back: true))
        }
        .frame(width: width, height: height)
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.55)
    }

    private var front: some View {
        let side = width * 0.56
        return VStack(spacing: 0) {
            Text(verbatim: "#\(artist.rank)").font(display: 40, 800)
            Artwork(url: artist.image, radius: 0, round: true)
                .frame(width: side, height: side)
                .padding(.top, 14)
            Text(artist.name)
                .font(display: 26, 800)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .padding(.top, 18)
            Text(verbatim: "\(n(artist.minutes)) minutes")
                .font(sans: 16, 600)
                .foregroundStyle(Color.white.opacity(0.72))
                .padding(.top, 6)
        }
        .padding(20)
        .frame(width: width, height: height)
        .background(face(tint))
    }

    private var back: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(artist.name).font(display: 22, 800).lineLimit(1).minimumScaleFactor(0.6).padding(.bottom, 8)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                VStack(alignment: .leading, spacing: 3) {
                    Text(r.0.uppercased()).font(sans: 11, 700).tracking(1.6).foregroundStyle(Color.white.opacity(0.55))
                    Text(r.1).font(display: 22, 700).lineLimit(1).minimumScaleFactor(0.6)
                }
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.12)).frame(height: 1) }
            }
            Spacer(minLength: 0)
        }
        .padding(22)
        .frame(width: width, height: height)
        .background(face(Color.black.opacity(0.6)))
    }

    private var rows: [(String, String)] {
        var r: [(String, String)] = []
        if let d = WrappedFormat.date(artist.firstPlayed) { r.append(("First played", WrappedFormat.uk(d, "d MMM"))) }
        r.append(("Days listened", n(artist.days)))
        r.append(("Songs played", n(artist.tracks)))
        if let s = artist.topSong { r.append(("Top song", s)) }
        return r
    }

    private func face(_ fill: Color) -> some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(fill)
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
    }
}

/// Shows one face of the card for the first half of the turn and the other for the second.
private struct WrappedFace: ViewModifier, Animatable {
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

struct WrappedTopArtistSlide: View {
    let artist: WrappedArtist
    let size: CGSize

    var body: some View {
        let side = min(230, size.width * 0.6, size.height * 0.38)
        SlideColumn {
            WrappedKicker("Your top artist")
            Artwork(url: artist.image, radius: 0, round: true)
                .frame(width: side, height: side)
                .coverShadow()
                .padding(.top, 24)
                .wrappedReveal(0.1, y: 0, scale: 0.7)
            Text(artist.name).wrappedTitle(36).padding(.top, 24)
            Text(verbatim: "\(n(artist.minutes)) minutes and \(n(artist.plays)) plays.")
                .wrappedBody()
                .padding(.top, 8)
                .wrappedReveal(0.5)
        }
    }
}

struct WrappedTopArtistsSlide: View {
    let artists: [WrappedArtist]

    var body: some View {
        let top = Double(max(1, artists.first.map { $0.minutes > 0 ? $0.minutes : $0.plays } ?? 1))
        SlideColumn {
            VStack(spacing: 16) {
                WrappedKicker("Your top artists").padding(.bottom, 8)
                ForEach(Array(artists.enumerated()), id: \.offset) { i, a in
                    HStack(spacing: 12) {
                        Text(String(a.rank))
                            .font(display: 18, 800)
                            .foregroundStyle(Color.white.opacity(0.55))
                            .frame(width: 22)
                        Artwork(url: a.image, radius: 0, round: true).frame(width: 46, height: 46)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(a.name).font(sans: 15, 700).lineLimit(1)
                                Spacer(minLength: 4)
                                Text(verbatim: "\(n(a.minutes)) minutes")
                                    .font(sans: 12, 600)
                                    .foregroundStyle(Color.white.opacity(0.6))
                                    .lineLimit(1)
                            }
                            WrappedMeter(fraction: Double(a.minutes > 0 ? a.minutes : a.plays) / top, delay: 0.3 + Double(i) * 0.12)
                        }
                    }
                    .wrappedReveal(0.15 + Double(i) * 0.12, x: -28, y: 0)
                }
            }
        }
    }
}

private struct WrappedMeter: View {
    let fraction: Double
    let delay: Double
    @State private var grown = false

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.16))
                Capsule().fill(Color.white).frame(width: g.size.width * CGFloat(grown ? max(0, min(1, fraction)) : 0))
            }
        }
        .frame(height: 6)
        .onAppear {
            withAnimation(.easeOut(duration: 0.8).delay(delay)) { grown = true }
        }
    }
}

// MARK: 16 time machine

/// The years before, from Last.fm: one chip per year, moving on every few seconds.
/// The year shown follows the story clock, so holding to pause holds it too.
struct WrappedTimeMachineSlide: View {
    let years: [WrappedPastYear]
    let size: CGSize
    let clock: StoryClock

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { ctx in
            let e = clock.elapsed(at: ctx.date)
            let revealed = e >= WrappedTimeMachine.lead
            let step = Int(max(0, e - WrappedTimeMachine.lead) / WrappedTimeMachine.step)
            let active = min(max(0, years.count - 1), step)
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                VStack(spacing: 10) {
                    Text("One more thing").wrappedTitle(revealed ? 26 : 36)
                    Text("Here's who you played most in the years before.").wrappedBody(revealed ? 15 : 19)
                }
                .allowsHitTesting(false)
                if revealed, years.indices.contains(active) {
                    VStack(spacing: 18) {
                        chips(active)
                        year(years[active])
                            .id(active)
                            .transition(AnyTransition.opacity)
                            .allowsHitTesting(false)
                    }
                    .padding(.top, 22)
                    .transition(AnyTransition.opacity.combined(with: AnyTransition.offset(y: 24)))
                }
                Spacer(minLength: 0)
                Text(verbatim: "From your Last.fm history")
                    .font(sans: 12, 500)
                    .foregroundStyle(Color.white.opacity(0.5))
                    .allowsHitTesting(false)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.4), value: revealed)
            .animation(.easeInOut(duration: 0.35), value: active)
        }
    }

    private func chips(_ active: Int) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                ForEach(Array(years.enumerated()), id: \.offset) { i, y in chip(i, y, active: active).fixedSize() }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 66), spacing: 8)], spacing: 8) {
                ForEach(Array(years.enumerated()), id: \.offset) { i, y in chip(i, y, active: active) }
            }
        }
    }

    private func chip(_ i: Int, _ y: WrappedPastYear, active: Int) -> some View {
        Button {
            clock.seek(WrappedTimeMachine.lead + WrappedTimeMachine.step * Double(i))
        } label: {
            Text(String(y.year))
                .font(sans: 14, 700)
                .foregroundStyle(i == active ? Color.black : Color.white)
                .padding(.horizontal, 14)
                .frame(minWidth: 60)
                .frame(height: 34)
                .background(Capsule().fill(i == active ? Color.white : Color.white.opacity(0.14)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func year(_ y: WrappedPastYear) -> some View {
        let side = min(150, size.width * 0.4, size.height * 0.22)
        return VStack(spacing: 0) {
            Text(String(y.year)).font(display: 60, 800).lineLimit(1)
            Artwork(url: y.image, radius: 0, round: true)
                .frame(width: side, height: side)
                .coverShadow()
                .padding(.top, 6)
            Text(y.artist).wrappedTitle(26).lineLimit(2).padding(.top, 14)
            Text(verbatim: "\(n(y.plays)) plays that year").wrappedBody(16).padding(.top, 4)
            if let t = y.track {
                Text(verbatim: "Most played: \(t)").wrappedNote().lineLimit(2).padding(.top, 4)
            }
        }
    }
}

// MARK: 17 and 18

struct WrappedPersonalitySlide: View {
    let personality: WrappedPersonality

    var body: some View {
        SlideColumn {
            WrappedKicker("Your listening type")
            Text(personality.title)
                .wrappedTitle(46)
                .padding(.top, 18)
                .wrappedReveal(0.1, y: 0, scale: 0.7)
            if !personality.blurb.isEmpty {
                Text(personality.blurb).wrappedBody(19).padding(.top, 14).wrappedReveal(0.5)
            }
        }
    }
}

struct WrappedBiggestDaySlide: View {
    let day: WrappedDay

    var body: some View {
        SlideColumn {
            WrappedKicker("Your biggest day")
            Text(WrappedFormat.day(day.date))
                .wrappedTitle(40)
                .padding(.top, 18)
                .wrappedReveal(0.1, y: 24)
            Text(verbatim: "\(n(day.minutes)) minutes, \(n(day.streams)) songs")
                .wrappedBody()
                .padding(.top, 16)
                .wrappedReveal(0.5)
        }
    }
}
