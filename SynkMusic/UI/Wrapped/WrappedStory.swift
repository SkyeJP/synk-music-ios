import SwiftUI
import UIKit

/// The slides in the order every SYNK app shows them; a slide is left out when its data is missing.
enum WrappedSlide: Hashable {
    case intro, firstSong, minutes, genres, listeningAge, songsIntro
    case song(Int)
    case topSong, topSongs, topAlbum, topAlbums, artistsIntro, artistCards, topArtist, topArtists
    case timeMachine, personality, biggestDay, summary

    static func build(_ d: WrappedData) -> [WrappedSlide] {
        var s: [WrappedSlide] = [.intro]
        if d.firstSong != nil { s.append(.firstSong) }
        s.append(.minutes)
        if !d.topGenres.isEmpty { s.append(.genres) }
        if d.listeningAge != nil { s.append(.listeningAge) }
        if d.topSongs.count >= 3 { s += [.songsIntro, .song(2)] }
        if d.topSongs.count >= 2 { s.append(.song(1)) }
        if !d.topSongs.isEmpty { s += [.topSong, .topSongs] }
        if !d.topAlbums.isEmpty { s.append(.topAlbum) }
        if d.topAlbums.count >= 2 { s.append(.topAlbums) }
        if !d.topArtists.isEmpty { s += [.artistsIntro, .artistCards, .topArtist] }
        if d.topArtists.count >= 2 { s.append(.topArtists) }
        if !d.pastYears.isEmpty { s.append(.timeMachine) }
        if d.personality != nil { s.append(.personality) }
        if d.biggestDay != nil { s.append(.biggestDay) }
        s.append(.summary)
        return s
    }

    /// How long the slide shows before moving on; nil waits for the user.
    func seconds(_ d: WrappedData) -> Double? {
        switch self {
        case .artistCards, .summary: return nil
        case .song, .topSong: return 6
        case .timeMachine: return WrappedTimeMachine.lead + WrappedTimeMachine.step * Double(max(1, d.pastYears.count))
        default: return 7
        }
    }

    /// Slides with buttons; on the others every touch goes to the story.
    var interactive: Bool {
        switch self {
        case .topSongs, .artistCards, .timeMachine, .summary: return true
        default: return false
        }
    }
}

/// "Save as playlist" on the top songs slide.
enum WrappedSave: Equatable {
    case idle, saving, saved
    case failed(String)
}

enum WrappedTimeMachine {
    static let lead = 2.0
    static let step = 3.5
}

enum WrappedPalette {
    static let pairs: [(Color, Color)] = [
        (Color(hex: 0x2F6BFF), Color(hex: 0x0B1F66)),
        (Color(hex: 0x18C29C), Color(hex: 0x064A3F)),
        (Color(hex: 0xFF8A00), Color(hex: 0x7A2E00)),
        (Color(hex: 0x8B5CF6), Color(hex: 0x2E1065)),
        (Color(hex: 0x00B4D8), Color(hex: 0x023E8A)),
        (Color(hex: 0xF2C94C), Color(hex: 0x6B4E00)),
        (Color(hex: 0x4ADE80), Color(hex: 0x14532D)),
    ]
    static let night = Color(hex: 0x070708)

    static func pair(_ i: Int) -> (Color, Color) { pairs[abs(i) % pairs.count] }
}

/// Time on the current slide. A plain class so ticking never redraws the story;
/// the progress bars and timed slides read it from their own timelines.
final class StoryClock {
    private var start = Date()
    private var banked: TimeInterval = 0
    private var running = true

    func elapsed(at now: Date = Date()) -> TimeInterval {
        banked + (running ? max(0, now.timeIntervalSince(start)) : 0)
    }

    func reset() { seek(0) }

    func seek(_ t: TimeInterval) {
        banked = t
        start = Date()
    }

    func pause() {
        guard running else { return }
        banked += max(0, Date().timeIntervalSince(start))
        running = false
    }

    func resume() {
        guard !running else { return }
        start = Date()
        running = true
    }
}

/// SYNK Wrapped as a full-screen story: tap the right two thirds for next, the
/// left third for back, hold to pause, swipe sideways to move.
struct WrappedStory: View {
    let data: WrappedData
    let link: String?
    let onClose: () -> Void
    let onOpenPlaylist: (String) -> Void
    private let slides: [WrappedSlide]
    private let cards: [WrappedArtist]

    @State private var index = 0
    @State private var clock = StoryClock()
    @State private var card = 0
    @State private var flipped = false
    @State private var press: Press?
    @State private var playlistSave = WrappedSave.idle
    @State private var saveTask: Task<Void, Never>?
    @GestureState private var pressing = false
    @Environment(\.scenePhase) private var scenePhase

    private struct Press: Equatable {
        var at: CGPoint
        var time: Date
    }

    init(data: WrappedData, link: String?, onClose: @escaping () -> Void, onOpenPlaylist: @escaping (String) -> Void) {
        self.data = data
        self.link = link
        self.onClose = onClose
        self.onOpenPlaylist = onOpenPlaylist
        slides = WrappedSlide.build(data)
        cards = Array(data.topArtists.prefix(5).reversed())
    }

    private var slide: WrappedSlide { slides[min(index, slides.count - 1)] }
    private var paused: Bool { pressing || playlistSave == .saving || scenePhase != .active }

    var body: some View {
        ZStack {
            WrappedPalette.night.ignoresSafeArea()
            ZStack {
                WrappedBackdrop(pair: WrappedPalette.pair(index))
                    .id(index)
                    .transition(AnyTransition.opacity)
            }
            .ignoresSafeArea()
            GeometryReader { g in
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(pressGesture(width: g.size.width))
            }
            .ignoresSafeArea()
            VStack(spacing: 0) {
                WrappedBars(count: slides.count, index: index, seconds: slide.seconds(data), fraction: waitFraction, clock: clock)
                    .padding(.horizontal, 12)
                    .padding(.top, 8)
                    .allowsHitTesting(false)
                HStack {
                    Spacer()
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Color.black.opacity(0.35)))
                            .contentShape(Circle())
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel("Close")
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                GeometryReader { g in
                    ZStack {
                        content(slide, size: g.size)
                            .allowsHitTesting(slide.interactive)
                            .frame(width: g.size.width, height: g.size.height)
                            .id(index)
                            .transition(AnyTransition.asymmetric(
                                insertion: AnyTransition.opacity.combined(with: AnyTransition.offset(y: 16)),
                                removal: AnyTransition.opacity
                            ))
                    }
                    .frame(width: g.size.width, height: g.size.height)
                }
                .padding(.horizontal, 24)
                .padding(.top, 4)
                .padding(.bottom, 12)
            }
            .foregroundStyle(Color.white)
        }
        .statusBarHidden(true)
        .onAppear { clock.reset() }
        .onDisappear { saveTask?.cancel() }
        .onChange(of: paused) { _, p in
            if p { clock.pause() } else { clock.resume() }
        }
        .task(id: index) {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                if Task.isCancelled { return }
                guard let limit = slide.seconds(data) else { continue }
                if clock.elapsed() >= limit {
                    next()
                    return
                }
            }
        }
    }

    private var waitFraction: Double {
        if slide == .artistCards, !cards.isEmpty { return Double(min(card + 1, cards.count)) / Double(cards.count) }
        return 1
    }

    /// Saves "Your Top Songs {year}", says so, then opens it.
    private func savePlaylist() {
        if playlistSave == .saving || playlistSave == .saved { return }
        playlistSave = .saving
        let year = data.year
        saveTask = Task {
            do {
                let r = try await API.shared.saveWrappedPlaylist(year: year)
                if Task.isCancelled { return }
                playlistSave = .saved
                await LibraryModel.shared.loadPlaylists()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled || r.playlistId.isEmpty { return }
                onOpenPlaylist(r.playlistId)
            } catch {
                if Task.isCancelled { return }
                playlistSave = .failed((error as? APIError)?.message ?? "Couldn't save the playlist")
            }
        }
    }

    // MARK: navigation

    private func next() {
        guard index < slides.count - 1 else { return }
        go(index + 1)
    }

    private func back() {
        guard index > 0 else {
            clock.reset()
            return
        }
        go(index - 1)
    }

    private func go(_ i: Int) {
        clock.reset()
        if slides[i] == .artistCards {
            card = 0
            flipped = false
        }
        withAnimation(.easeInOut(duration: 0.35)) { index = i }
    }

    private func pressGesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($pressing) { _, state, _ in state = true }
            .onChanged { v in
                if press?.at != v.startLocation { press = Press(at: v.startLocation, time: v.time) }
            }
            .onEnded { v in
                let held = v.time.timeIntervalSince(press?.time ?? v.time)
                press = nil
                let dx = v.translation.width, dy = v.translation.height
                if abs(dx) > 50 && abs(dx) > abs(dy) {
                    if dx < 0 { next() } else { back() }
                } else if held < 0.35 && abs(dx) < 10 && abs(dy) < 10 {
                    if v.startLocation.x < width / 3 { back() } else { next() }
                }
            }
    }

    // MARK: slides

    @ViewBuilder
    private func content(_ s: WrappedSlide, size: CGSize) -> some View {
        switch s {
        case .intro:
            WrappedIntroSlide(data: data, size: size)
        case .firstSong:
            if let f = data.firstSong { WrappedFirstSongSlide(song: f, year: data.year, size: size) }
        case .minutes:
            WrappedMinutesSlide(data: data, clock: clock)
        case .genres:
            WrappedGenresSlide(data: data)
        case .listeningAge:
            if let a = data.listeningAge { WrappedAgeSlide(age: a, clock: clock) }
        case .songsIntro:
            WrappedSongsIntroSlide(data: data)
        case .song(let i):
            if data.topSongs.indices.contains(i) { WrappedCountdownSlide(song: data.topSongs[i], size: size) }
        case .topSong:
            if let t = data.topSongs.first { WrappedTopSongSlide(song: t, size: size) }
        case .topSongs:
            WrappedTopSongsSlide(songs: Array(data.topSongs.prefix(5)), canSave: !data.playlist.isEmpty,
                                 state: playlistSave, onSave: { savePlaylist() })
        case .topAlbum:
            if let a = data.topAlbums.first { WrappedTopAlbumSlide(album: a, size: size) }
        case .topAlbums:
            WrappedTopAlbumsSlide(albums: Array(data.topAlbums.prefix(5)))
        case .artistsIntro:
            WrappedArtistsIntroSlide(data: data)
        case .artistCards:
            WrappedArtistCardsSlide(artists: cards, size: size, tint: WrappedPalette.pair(index).1,
                                    card: $card, flipped: $flipped, onContinue: { next() })
        case .topArtist:
            if let a = data.topArtists.first { WrappedTopArtistSlide(artist: a, size: size) }
        case .topArtists:
            WrappedTopArtistsSlide(artists: Array(data.topArtists.prefix(5)))
        case .timeMachine:
            WrappedTimeMachineSlide(years: data.pastYears, size: size, clock: clock)
        case .personality:
            if let p = data.personality { WrappedPersonalitySlide(personality: p) }
        case .biggestDay:
            if let d = data.biggestDay { WrappedBiggestDaySlide(day: d) }
        case .summary:
            WrappedSummarySlide(data: data, link: link, pair: WrappedPalette.pair(index))
        }
    }
}

// MARK: chrome

/// One bar per slide; the current one fills over the slide's time.
private struct WrappedBars: View {
    let count: Int
    let index: Int
    let seconds: Double?
    let fraction: Double
    let clock: StoryClock

    var body: some View {
        TimelineView(.animation) { ctx in
            let f: Double = seconds.map { min(1, clock.elapsed(at: ctx.date) / max(0.1, $0)) } ?? fraction
            HStack(spacing: 4) {
                ForEach(0..<count, id: \.self) { i in
                    WrappedBarSegment(fill: i < index ? 1 : (i == index ? f : 0))
                }
            }
        }
        .frame(height: 3)
    }
}

private struct WrappedBarSegment: View {
    let fill: Double

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.28))
                Capsule().fill(Color.white).frame(width: g.size.width * CGFloat(max(0, min(1, fill))))
            }
        }
    }
}

/// A few large angular shapes in the slide's colour pair on a near-black ground.
struct WrappedBackdrop: View {
    let pair: (Color, Color)
    var still = false

    private static let topA = [CGPoint(x: -10, y: -10), CGPoint(x: 70, y: -10), CGPoint(x: 48, y: 34), CGPoint(x: 18, y: 20), CGPoint(x: 34, y: 60), CGPoint(x: -10, y: 44)]
    private static let topB = [CGPoint(x: 40, y: -10), CGPoint(x: 110, y: -10), CGPoint(x: 110, y: 30), CGPoint(x: 74, y: 44), CGPoint(x: 52, y: 14)]
    private static let topC = [CGPoint(x: -10, y: 30), CGPoint(x: 26, y: 42), CGPoint(x: 4, y: 74)]
    private static let bottomA = [CGPoint(x: 110, y: 190), CGPoint(x: 30, y: 190), CGPoint(x: 54, y: 146), CGPoint(x: 84, y: 160), CGPoint(x: 66, y: 120), CGPoint(x: 110, y: 138)]
    private static let bottomB = [CGPoint(x: 60, y: 190), CGPoint(x: -10, y: 190), CGPoint(x: -10, y: 150), CGPoint(x: 28, y: 136), CGPoint(x: 50, y: 168)]
    private static let bottomC = [CGPoint(x: 110, y: 148), CGPoint(x: 74, y: 136), CGPoint(x: 96, y: 106)]

    var body: some View {
        if still {
            shapes(top: 0, bottom: 0)
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: false)) { ctx in
                let t = ctx.date.timeIntervalSinceReferenceDate
                shapes(top: CGFloat(-4 * (0.5 - 0.5 * cos(t * 2 * Double.pi / 9))),
                       bottom: CGFloat(4 * (0.5 - 0.5 * cos(t * 2 * Double.pi / 11))))
            }
        }
    }

    private func shapes(top: CGFloat, bottom: CGFloat) -> some View {
        ZStack {
            WrappedPoly(points: Self.topA, lift: top).fill(pair.0)
            WrappedPoly(points: Self.topB, lift: top).fill(pair.1.opacity(0.85))
            WrappedPoly(points: Self.topC, lift: top).fill(pair.0.opacity(0.55))
            WrappedPoly(points: Self.bottomA, lift: bottom).fill(pair.1)
            WrappedPoly(points: Self.bottomB, lift: bottom).fill(pair.0.opacity(0.85))
            WrappedPoly(points: Self.bottomC, lift: bottom).fill(pair.1.opacity(0.55))
        }
    }
}

/// A polygon in a 100 x 180 box that fills the frame like an SVG slice.
struct WrappedPoly: Shape {
    let points: [CGPoint]
    var lift: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let s = max(rect.width / 100, rect.height / 180)
        let ox = rect.midX - 50 * s
        let oy = rect.midY - 90 * s
        var p = Path()
        for (i, pt) in points.enumerated() {
            let q = CGPoint(x: ox + pt.x * s, y: oy + (pt.y + lift) * s)
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        p.closeSubpath()
        return p
    }
}
