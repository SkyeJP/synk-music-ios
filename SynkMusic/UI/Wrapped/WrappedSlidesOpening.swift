import SwiftUI

/// A centred column that fills the slide.
struct WrappedColumn<Content: View>: View {
    var spacing: CGFloat = 0
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(spacing: spacing) { content() }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// A big line, then a smaller one 1.2 s later: the transition slides.
struct WrappedPairSlide: View {
    let title: String
    let then: String
    let step: Int

    var body: some View {
        WrappedColumn(spacing: 22) {
            Text(verbatim: title).wrappedHeadline(44, lines: 4).wrappedIn(0, y: 24)
            if !then.isEmpty {
                Text(verbatim: then).wrappedCopy(21).wrappedThen(step)
            }
        }
    }
}

// MARK: 1 intro

struct WrappedIntroSlide: View {
    let name: String
    let step: Int
    let size: CGSize

    var body: some View {
        let line: String = name.isEmpty ? "Buckle up" : "Buckle up, \(name)"
        WrappedColumn(spacing: 18) {
            WrappedLogoPulse(size: min(150, size.width * 0.4))
                .wrappedIn(0, y: 0, scale: 0.6)
            Text(verbatim: line)
                .wrappedHeadline(46, lines: 3)
                .wrappedThen(step)
        }
    }
}

// MARK: 2 opened

struct WrappedOpenedSlide: View {
    let count: Int
    let step: Int
    let size: CGSize
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        let side = min(size.width * 0.86, size.height * 0.46)
        let line: String = count == 1
            ? "1 person has opened their SYNK Wrapped."
            : "\(WrappedFormat.n(count)) people have opened their SYNK Wrapped."
        WrappedColumn(spacing: 0) {
            WrappedGlobe(tint: ink)
                .frame(width: side, height: side)
                .wrappedIn(0, y: 0, scale: 0.8)
            VStack(spacing: 14) {
                Text(verbatim: line).wrappedHeadline(34, lines: 3)
                Text("You're next.").wrappedCopy(20, weight: 600)
            }
            .padding(.top, 20)
            .wrappedThen(step)
        }
    }
}

// MARK: 3 first song

struct WrappedFirstSongSlide: View {
    let data: WrappedData
    let step: Int
    let size: CGSize

    var body: some View {
        let song = data.firstSong?.song ?? WrappedSongRef()
        let side = min(size.width * 0.56, size.height * 0.34)
        let behind = data.topSongs.first(where: { !$0.cover.isEmpty && $0.cover != song.cover })?.cover
        WrappedColumn(spacing: 0) {
            ZStack {
                if let behind {
                    WrappedArt(url: behind, radius: 8)
                        .frame(width: side * 0.86, height: side * 0.86)
                        .rotationEffect(.degrees(-13))
                        .offset(x: -side * 0.24, y: -side * 0.1)
                        .opacity(0.85)
                        .wrappedShadow()
                        .wrappedIn(0.05, x: -30, y: 0)
                }
                WrappedArt(url: song.cover, radius: 8)
                    .frame(width: side, height: side)
                    .rotationEffect(.degrees(7))
                    .offset(x: side * 0.12)
                    .wrappedShadow()
                    .wrappedIn(0.2, x: 30, y: 0)
            }
            .frame(height: side * 1.25)
            VStack(spacing: 10) {
                if let when {
                    Text(verbatim: when).wrappedCopy(17, weight: 600)
                }
                Text(verbatim: "The first song you played in \(data.year)").wrappedHeadline(34)
                Text(verbatim: song.artist.isEmpty ? song.name : "\(song.name) by \(song.artist)")
                    .wrappedCopy(19, weight: 700)
                    .lineLimit(3)
            }
            .padding(.top, 26)
            .wrappedThen(step)
        }
    }

    private var when: String? {
        guard let d = WrappedFormat.date(data.firstSong?.playedAt) else { return nil }
        return "On \(WrappedFormat.uk(d, "d MMMM")) at \(WrappedFormat.uk(d, "HH:mm"))"
    }
}

// MARK: 5 minutes

/// Counts up to the year's minutes over 2.5 s with a word that grows with it.
struct WrappedMinutesSlide: View {
    let minutes: Int
    let clock: StoryClock
    @Environment(\.wrappedStill) private var still

    var body: some View {
        if still {
            WrappedMinutesCount(minutes: minutes, progress: 1)
        } else {
            TimelineView(.animation) { ctx in
                WrappedMinutesCount(minutes: minutes, progress: min(1, clock.elapsed(at: ctx.date) / 2.5))
            }
        }
    }
}

private struct WrappedMinutesCount: View {
    let minutes: Int
    let progress: Double
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        let eased = 1 - pow(1 - progress, 3)
        let value = Int((Double(minutes) * eased).rounded())
        let share = minutes > 0 ? Double(value) / Double(minutes) : 1
        let word = share <= 0.25 ? "Nice" : (share <= 0.6 ? "Good job" : "Bravo")
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ZStack {
                Text(verbatim: word)
                    .wrappedHeadline(44, lines: 1)
                    .id(word)
                    .transition(AnyTransition.opacity.combined(with: AnyTransition.scale(scale: 0.85)))
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: word)
            Text(verbatim: WrappedFormat.n(value))
                .monospacedDigit()
                .font(display: 104, 800)
                .tracking(-4)
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.3)
                .padding(.top, 6)
            Text("minutes listened").wrappedCopy(22, weight: 600)
            Spacer(minLength: 0)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.16))
                    Capsule().fill(ink).frame(width: g.size.width * CGFloat(eased))
                }
            }
            .frame(height: 10)
            .padding(.bottom, 6)
        }
    }
}

// MARK: 7 listening age

struct WrappedListeningAgeSlide: View {
    let age: WrappedListeningAge?
    let step: Int
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        WrappedColumn(spacing: 0) {
            Text("Your listening age").wrappedCopy(22, weight: 700).wrappedIn(0)
            Text(verbatim: String(age?.age ?? 0))
                .font(display: 220, 800)
                .tracking(-10)
                .foregroundStyle(ink)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .wrappedIn(0.15, y: 0, scale: 0.6)
            if let line {
                Text(verbatim: line).wrappedCopy(20).wrappedThen(step)
            }
        }
    }

    private var line: String? {
        if let l = age?.line { return l }
        if let e = age?.era { return "You kept going back to music from the \(e)." }
        return nil
    }
}

// MARK: 9 genres

/// The top genres as a big numbered list; tapping one plays its song.
struct WrappedGenresSlide: View {
    @ObservedObject var model: WrappedStoryModel
    let step: Int

    var body: some View {
        let genres = Array(model.data.topGenres.prefix(5))
        WrappedColumn(spacing: 0) {
            Text("Your top genres")
                .wrappedHeadline(40, lines: 2)
                .wrappedIn(0)
                .allowsHitTesting(false)
            VStack(spacing: 0) {
                ForEach(Array(genres.enumerated()), id: \.offset) { i, g in
                    WrappedGenreRow(rank: i + 1, name: g.name, playing: model.genre == i, last: i == genres.count - 1) {
                        model.genre = i
                    }
                    .wrappedIn(0.2 + Double(i) * 0.12, x: 24, y: 0)
                }
            }
            .padding(.top, 22)
            Text("Tap to change tracks")
                .wrappedCopy(16, weight: 600)
                .padding(.top, 22)
                .wrappedThen(step)
                .allowsHitTesting(false)
        }
    }
}

private struct WrappedGenreRow: View {
    let rank: Int
    let name: String
    let playing: Bool
    let last: Bool
    let action: () -> Void
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Text(verbatim: String(rank))
                    .font(display: 30, 800)
                    .foregroundStyle(ink)
                    .frame(width: 34, alignment: .leading)
                Text(verbatim: name)
                    .font(display: 30, 800)
                    .tracking(-1)
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Spacer(minLength: 8)
                if playing { WrappedBarsIcon(tint: ink) }
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
                if !last { Rectangle().fill(Color.white.opacity(0.2)).frame(height: 1) }
            }
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(Text(verbatim: "\(rank). \(name)"))
        .accessibilityAddTraits(playing ? .isSelected : [])
    }
}

// MARK: 10 and 11 sound status

struct WrappedSoundIntroSlide: View {
    let step: Int
    let size: CGSize

    var body: some View {
        let s = min(size.width * 0.3, 120)
        WrappedColumn(spacing: 0) {
            WrappedFloatingTrio(side: s)
                .frame(height: s * 1.9)
            VStack(spacing: 14) {
                Text("You and your music had chemistry").wrappedHeadline(38).wrappedThen(step, 1)
                Text("So what's your sound status?").wrappedCopy(21).wrappedThen(step, 2)
            }
            .padding(.top, 34)
        }
    }
}

/// The heart box, padlock heart and cherry floating in and bobbing.
private struct WrappedFloatingTrio: View {
    let side: CGFloat

    var body: some View {
        WrappedMotion { t in
            ZStack {
                WrappedHeartBox()
                    .frame(width: side, height: side)
                    .rotationEffect(.degrees(-12 + 4 * sin(t * 1.1)))
                    .offset(x: -side * 0.95, y: side * 0.25 + CGFloat(6 * sin(t * 1.3)))
                    .wrappedIn(0.05, x: -80, y: 40, scale: 0.5)
                WrappedPadlockHeart()
                    .frame(width: side * 1.1, height: side * 1.1)
                    .offset(y: -side * 0.35 + CGFloat(7 * sin(t + 1)))
                    .wrappedIn(0.25, y: -60, scale: 0.5)
                WrappedCherry()
                    .frame(width: side, height: side)
                    .rotationEffect(.degrees(10 + 4 * sin(t * 0.9)))
                    .offset(x: side * 0.95, y: side * 0.3 + CGFloat(6 * sin(t * 1.2 + 2)))
                    .wrappedIn(0.45, x: 80, y: 40, scale: 0.5)
            }
        }
    }
}

struct WrappedSoundStatusSlide: View {
    let status: WrappedSoundStatus?
    let step: Int
    let size: CGSize

    var body: some View {
        let side = min(size.width * 0.56, size.height * 0.32)
        WrappedColumn(spacing: 0) {
            Text("Your sound status").wrappedCopy(20, weight: 700).wrappedIn(0)
            Text(verbatim: status?.title ?? "")
                .wrappedHeadline(46, lines: 2)
                .padding(.top, 8)
                .wrappedIn(0.1, y: 20)
            WrappedSymbolCube(colors: WrappedTheme.gold.shapes)
                .frame(width: side, height: side)
                .padding(.vertical, 18)
                .wrappedIn(0.25, y: 0, scale: 0.6)
            if let line = status?.line {
                Text(verbatim: line).wrappedCopy(18).wrappedThen(step)
            }
        }
    }
}
