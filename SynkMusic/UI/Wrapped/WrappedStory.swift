import SwiftUI
import UIKit

/// Every slide in the order all SYNK apps show them (web docs/wrapped.md); a slide
/// is left out when its data is missing.
enum WrappedSlide: Hashable {
    case intro, opened, firstSong, minutesIntro, minutes, ageIntro, listeningAge, genresIntro, genres, soundIntro, soundStatus
    case songsIntro
    /// Index into topSongs: 2 is #3, 0 is #1.
    case song(Int)
    case topSongs, playlist, playlistsIntro, topPlaylists, albumsIntro, albumCrate, topAlbums, placeIntro, place
    case artistsIntro, cardPack, artistCards, topArtist, topArtists, twinIntro, twin, twinConnected, twinPick, timeMachineIntro
    /// Index into pastYears.
    case year(Int)
    case end, summary, party

    static func build(_ d: WrappedData, openedCount: Int?) -> [WrappedSlide] {
        var s: [WrappedSlide] = [.intro]
        if (openedCount ?? 0) > 0 { s.append(.opened) }
        if d.firstSong != nil { s.append(.firstSong) }
        if d.minutes > 0 { s += [.minutesIntro, .minutes] }
        if d.listeningAge != nil { s += [.ageIntro, .listeningAge] }
        if !d.topGenres.isEmpty { s += [.genresIntro, .genres] }
        if d.soundStatus != nil { s += [.soundIntro, .soundStatus] }
        if !d.topSongs.isEmpty {
            s.append(.songsIntro)
            if d.topSongs.count >= 3 { s.append(.song(2)) }
            if d.topSongs.count >= 2 { s.append(.song(1)) }
            s.append(.song(0))
            if d.topSongs.count >= 2 { s.append(.topSongs) }
        }
        if !d.playlist.isEmpty { s.append(.playlist) }
        if d.playlistCount >= 1, !d.topPlaylists.isEmpty { s += [.playlistsIntro, .topPlaylists] }
        if !d.topAlbums.isEmpty { s += [.albumsIntro, .albumCrate] }
        if d.topAlbums.count >= 2 { s.append(.topAlbums) }
        if d.listeningPlace != nil { s += [.placeIntro, .place] }
        if !d.topArtists.isEmpty { s += [.artistsIntro, .cardPack, .artistCards, .topArtist] }
        if d.topArtists.count >= 2 { s.append(.topArtists) }
        if let t = d.twin {
            s += [.twinIntro, .twin]
            if t.hasConnection { s.append(.twinConnected) }
            if t.pick != nil { s.append(.twinPick) }
        }
        if !d.pastYears.isEmpty {
            s.append(.timeMachineIntro)
            s += d.pastYears.indices.map { WrappedSlide.year($0) }
        }
        s += [.end, .summary, .party]
        return s
    }

    func key(_ d: WrappedData) -> String {
        switch self {
        case .intro: return "intro"
        case .opened: return "opened"
        case .firstSong: return "first-song"
        case .minutesIntro: return "minutes-intro"
        case .minutes: return "minutes"
        case .ageIntro: return "age-intro"
        case .listeningAge: return "listening-age"
        case .genresIntro: return "genres-intro"
        case .genres: return "genres"
        case .soundIntro: return "sound-intro"
        case .soundStatus: return "sound-status"
        case .songsIntro: return "songs-intro"
        case .song(let i): return "song-\(i + 1)"
        case .topSongs: return "top-songs"
        case .playlist: return "top-songs-playlist"
        case .playlistsIntro: return "playlists-intro"
        case .topPlaylists: return "top-playlists"
        case .albumsIntro: return "albums-intro"
        case .albumCrate: return "album-crate"
        case .topAlbums: return "top-albums"
        case .placeIntro: return "place-intro"
        case .place: return "listening-place"
        case .artistsIntro: return "artists-intro"
        case .cardPack: return "card-pack"
        case .artistCards: return "artist-cards"
        case .topArtist: return "top-artist"
        case .topArtists: return "top-artists"
        case .twinIntro: return "twin-intro"
        case .twin: return "twin"
        case .twinConnected: return "twin-connected"
        case .twinPick: return "twin-pick"
        case .timeMachineIntro: return "time-machine-intro"
        case .year(let i): return "year-\(d.pastYears.indices.contains(i) ? d.pastYears[i].year : i)"
        case .end: return "end"
        case .summary: return "summary"
        case .party: return "party"
        }
    }

    var theme: WrappedTheme {
        switch self {
        case .intro, .opened, .songsIntro, .song, .topSongs, .playlist, .artistsIntro, .cardPack, .timeMachineIntro, .end, .summary, .party:
            return .ripple
        case .firstSong, .genresIntro, .genres, .placeIntro, .place: return .coral
        case .minutesIntro, .playlistsIntro, .topPlaylists: return .lime
        case .minutes, .twinIntro, .twin, .twinConnected, .twinPick: return .mint
        case .ageIntro, .listeningAge, .albumsIntro, .albumCrate, .topAlbums, .artistCards, .topArtist, .topArtists: return .violet
        case .soundIntro, .soundStatus: return .gold
        case .year(let i): return [WrappedTheme.violet, .coral, .lime, .mint, .gold, .ripple][i % 6]
        }
    }

    /// How many "then" parts follow the first; each shows 1.2 s after the last.
    var steps: Int {
        switch self {
        case .minutes, .song(2), .topSongs, .playlistsIntro, .albumCrate, .cardPack, .artistCards, .topArtist, .topArtists, .twin,
             .year, .summary:
            return 0
        case .soundIntro, .end: return 2
        default: return 1
        }
    }

    /// Time on the slide after its last part shows; nil waits for the user.
    var seconds: Double? {
        switch self {
        case .albumCrate, .cardPack, .artistCards, .summary, .party: return nil
        case .song: return 6
        default: return 7
        }
    }

    /// Slides with "Share this story".
    var share: Bool {
        switch self {
        case .firstSong, .minutes, .listeningAge, .genres, .soundStatus, .song(0), .topSongs, .topPlaylists, .topAlbums, .place,
             .topArtist, .topArtists, .twin, .year:
            return true
        default: return false
        }
    }

    /// Slides with their own buttons or gestures; on the others every touch goes to the story.
    var interactive: Bool {
        switch self {
        case .genres, .playlist, .topPlaylists, .albumCrate, .place, .cardPack, .artistCards, .twinPick, .year, .summary, .party:
            return true
        default: return false
        }
    }

    /// The round Next button; slides that wait for a gesture have their own.
    var nextButton: Bool {
        switch self {
        case .albumCrate, .cardPack, .artistCards, .party: return false
        default: return true
        }
    }

    var isCover: Bool {
        if case .song = self { return true }
        return false
    }

    var chapter: WrappedChapter? {
        switch self {
        case .ageIntro, .listeningAge: return .age
        case .genresIntro, .genres: return .genres
        case .soundIntro, .soundStatus: return .sound
        case .songsIntro, .song, .topSongs, .playlist: return .songs
        case .albumsIntro, .albumCrate, .topAlbums: return .albums
        case .placeIntro, .place: return .place
        case .artistsIntro, .cardPack, .artistCards, .topArtist, .topArtists: return .artists
        case .twinIntro, .twin, .twinConnected, .twinPick: return .twin
        case .timeMachineIntro, .year: return .timeMachine
        default: return nil
        }
    }
}

/// The chapters Home offers to revisit.
enum WrappedChapter: String, CaseIterable {
    case age, genres, sound, songs, albums, place, artists, twin, timeMachine

    var title: String {
        switch self {
        case .age: return "Listening Age"
        case .genres: return "Top Genres"
        case .sound: return "Sound Status"
        case .songs: return "Top Songs"
        case .albums: return "Top Albums"
        case .place: return "Listening Place"
        case .artists: return "Top Artists"
        case .twin: return "Audio Twin"
        case .timeMachine: return "Time Machine"
        }
    }

    var theme: WrappedTheme {
        switch self {
        case .age, .albums: return .violet
        case .genres, .place: return .coral
        case .sound: return .gold
        case .songs, .artists, .timeMachine: return .ripple
        case .twin: return .mint
        }
    }
}

/// What this device remembers of each year's story: the furthest slide and the chapters seen.
enum WrappedProgress {
    private static func key(_ year: Int, _ what: String) -> String { "synk.wrapped.\(year).\(what)" }

    static func furthest(_ year: Int) -> Int? {
        let d = UserDefaults.standard
        return d.object(forKey: key(year, "furthest")) == nil ? nil : d.integer(forKey: key(year, "furthest"))
    }

    static func seen(_ year: Int) -> Set<WrappedChapter> {
        Set((UserDefaults.standard.stringArray(forKey: key(year, "seen")) ?? []).compactMap { WrappedChapter(rawValue: $0) })
    }

    static func reached(_ year: Int, index: Int, chapter: WrappedChapter?) {
        let d = UserDefaults.standard
        if index > (furthest(year) ?? -1) { d.set(index, forKey: key(year, "furthest")) }
        if let chapter {
            var s = seen(year)
            if s.insert(chapter).inserted { d.set(s.map { $0.rawValue }, forKey: key(year, "seen")) }
        }
    }
}

/// "Add to your library" and "Add to Liked Songs".
enum WrappedSave: Equatable {
    case idle, saving, saved
    case failed(String)
}

/// Time on the current slide. A plain class so ticking never redraws the story;
/// the progress bars and timed pieces read it from their own timelines.
final class StoryClock {
    private var start = Date()
    private var banked: TimeInterval = 0
    private var running = true

    func elapsed(at now: Date = Date()) -> TimeInterval {
        banked + (running ? max(0, now.timeIntervalSince(start)) : 0)
    }

    func reset() {
        banked = 0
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

extension Array {
    subscript(wrappedSafe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

/// Everything the story and its slides share: where it is, the "then" step, the
/// interactive bits and the music.
@MainActor
final class WrappedStoryModel: ObservableObject {
    static let thenDelay = 1.2

    let data: WrappedData
    let link: String?
    let slides: [WrappedSlide]
    let cards: [WrappedArtist]
    let crate: [WrappedAlbum]
    let clock = StoryClock()
    let sound = WrappedSound()
    let avatar: String?

    @Published private(set) var index = 0
    @Published private(set) var step = 0
    let openedCount: Int?
    @Published var genre = 0 { didSet { playSlideSong() } }
    @Published var placeSong = 0 { didSet { playSlideSong() } }
    @Published var crateIndex = 0 { didSet { playSlideSong() } }
    @Published var card = 0 { didSet { playSlideSong() } }
    @Published var flipped = false
    @Published var ripped = false
    @Published var page = 0
    @Published var save = WrappedSave.idle { didSet { updateClock() } }
    @Published var like = WrappedSave.idle
    @Published var sharing = false { didSet { updateClock() } }
    var holding = false { didSet { updateClock() } }
    private var sceneActive = true
    private var began = false

    var onClose: () -> Void = {}
    var onOpenPlaylist: (String) -> Void = { _ in }
    var onPlaylistSaved: (String) -> Void = { _ in }
    var onParty: () -> Void = {}

    init(data: WrappedData, link: String?, openedCount: Int?, start: WrappedChapter?, avatar: String?) {
        self.data = data
        self.link = link
        self.openedCount = openedCount
        self.avatar = avatar
        slides = WrappedSlide.build(data, openedCount: openedCount)
        cards = Array(data.topArtists.prefix(5).reversed())
        crate = Array(data.topAlbums.prefix(5).reversed())
        if let start, let i = slides.firstIndex(where: { $0.chapter == start }) { index = i }
    }

    var slide: WrappedSlide { slides[min(index, slides.count - 1)] }
    var lead: Double { Double(slide.steps) * WrappedStoryModel.thenDelay }
    var theme: WrappedTheme { slide.theme }

    var backdrop: WrappedBackdropKind { backdrop(for: slide) }
    var ink: Color { ink(for: slide) }

    func backdrop(for s: WrappedSlide) -> WrappedBackdropKind {
        switch s {
        case .song(let i): return .cover(data.topSongs[wrappedSafe: i]?.cover ?? "")
        case .timeMachineIntro: return .swirl(s.theme)
        case .place: return .scene(data.listeningPlace?.kind ?? "")
        default: return .ripple(s.theme)
        }
    }

    func ink(for s: WrappedSlide) -> Color { s.isCover || s == .place ? Color.white : s.theme.headline }

    /// How full the current bar is on slides that wait for the user.
    var waitFraction: Double {
        switch slide {
        case .albumCrate: return crate.isEmpty ? 1 : Double(crateIndex + 1) / Double(crate.count)
        case .artistCards: return cards.isEmpty ? 1 : Double(card + 1) / Double(cards.count)
        case .cardPack: return ripped ? 1 : 0
        case .summary: return Double(page + 1) / 3
        default: return 1
        }
    }

    // MARK: lifecycle

    func begin() {
        guard !began else { return }
        began = true
        clock.reset()
        sound.start()
        playSlideSong()
        WrappedProgress.reached(data.year, index: index, chapter: slide.chapter)
        let year = data.year
        Task { _ = try? await API.shared.wrappedOpened(year: year) }
    }

    func end() {
        sound.stop()
    }

    func scene(active: Bool) {
        guard began, active != sceneActive else { return }
        sceneActive = active
        updateClock()
        if active {
            sound.start()
            playSlideSong()
        } else {
            sound.stop()
        }
    }

    func close() { onClose() }

    func tick() {
        guard began else { return }
        let e = clock.elapsed()
        let s = min(slide.steps, Int(e / WrappedStoryModel.thenDelay))
        if s != step { step = s }
        guard let limit = slide.seconds else { return }
        if e >= lead + limit { next() }
    }

    private func updateClock() {
        if holding || !sceneActive || sharing || save == .saving { clock.pause() } else { clock.resume() }
    }

    // MARK: moving

    func next() {
        if index < slides.count - 1 { go(index + 1) }
    }

    func back() {
        if index > 0 {
            go(index - 1)
        } else {
            clock.reset()
            step = 0
        }
    }

    func go(_ i: Int) {
        guard slides.indices.contains(i), !sharing else { return }
        clock.reset()
        step = 0
        withAnimation(.easeInOut(duration: 0.35)) { index = i }
        genre = 0
        placeSong = 0
        crateIndex = 0
        card = 0
        flipped = false
        ripped = false
        page = 0
        WrappedProgress.reached(data.year, index: i, chapter: slides[i].chapter)
        playSlideSong()
    }

    func go(_ slide: WrappedSlide) {
        if let i = slides.firstIndex(of: slide) { go(i) }
    }

    // MARK: sound

    /// The slide's song; nil keeps the last one playing.
    var slideSong: WrappedSongRef? {
        let d = data
        switch slide {
        case .intro: return d.soundtrack.intro
        case .firstSong: return d.firstSong?.song
        case .minutes: return d.soundtrack.minutes
        case .listeningAge: return d.listeningAge?.song
        case .genres: return d.topGenres[wrappedSafe: genre]?.song
        case .soundStatus: return d.soundStatus?.song
        case .song(let i): return d.topSongs[wrappedSafe: i]?.song
        case .topSongs: return d.soundtrack.countdown
        case .topPlaylists: return d.soundtrack.playlists
        case .albumsIntro: return d.soundtrack.albums
        case .albumCrate: return crate[wrappedSafe: crateIndex]?.song
        case .place: return d.listeningPlace?.songs[wrappedSafe: placeSong]
        case .artistsIntro, .cardPack: return d.soundtrack.artists
        case .artistCards: return cards[wrappedSafe: card]?.song
        case .topArtist: return d.topArtists.first?.song
        case .twin, .twinConnected: return d.soundtrack.twin
        case .twinPick: return d.twin?.pick
        case .timeMachineIntro: return d.soundtrack.timeMachine
        case .year(let i): return d.pastYears[wrappedSafe: i]?.song
        case .end: return d.soundtrack.end
        case .summary: return d.soundtrack.summary
        default: return nil
        }
    }

    func playSlideSong() {
        guard began, sceneActive else { return }
        sound.play(slideSong)
    }

    // MARK: actions

    /// Saves "Your Top Songs {year}", says so, then opens it.
    func savePlaylist() {
        if save == .saving || save == .saved { return }
        save = .saving
        let year = data.year
        Task {
            do {
                let r = try await API.shared.saveWrappedPlaylist(year: year)
                save = .saved
                if !r.playlistId.isEmpty { onPlaylistSaved(r.playlistId) }
                await LibraryModel.shared.loadPlaylists()
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                if !r.playlistId.isEmpty, slide == .playlist { onOpenPlaylist(r.playlistId) }
            } catch {
                save = .failed((error as? APIError)?.message ?? "Couldn't save the playlist")
            }
        }
    }

    /// The twin's pick into Liked Songs, with the app's normal like call.
    func likePick() {
        guard let id = data.twin?.pick?.id, like != .saving, like != .saved else { return }
        like = .saving
        Task {
            do {
                try await API.shared.setLiked(id, true)
                like = .saved
                LikesStore.shared.refresh()
            } catch {
                like = .failed((error as? APIError)?.message ?? "Couldn't add it")
            }
        }
    }

    func openPlaylist(_ id: String) { onOpenPlaylist(id) }
    func startParty() { onParty() }
}

/// SYNK Wrapped as a full-screen story with music: tap the right two thirds for next,
/// the left third for back, hold to pause, swipe sideways to move.
struct WrappedStory: View {
    @StateObject private var model: WrappedStoryModel
    @GestureState private var pressing = false
    @State private var pressedAt: Date?
    @Environment(\.scenePhase) private var scenePhase

    init(data: WrappedData, link: String?, openedCount: Int?, start: WrappedChapter? = nil, avatar: String?,
         onClose: @escaping () -> Void, onOpenPlaylist: @escaping (String) -> Void,
         onPlaylistSaved: @escaping (String) -> Void, onParty: @escaping () -> Void) {
        _model = StateObject(wrappedValue: {
            let m = WrappedStoryModel(data: data, link: link, openedCount: openedCount, start: start, avatar: avatar)
            m.onClose = onClose
            m.onOpenPlaylist = onOpenPlaylist
            m.onPlaylistSaved = onPlaylistSaved
            m.onParty = onParty
            return m
        }())
    }

    var body: some View {
        ZStack {
            WrappedTheme.ground.ignoresSafeArea()
            WrappedStoryBackdrop(model: model)
            GeometryReader { g in
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(pressGesture(width: g.size.width))
            }
            .ignoresSafeArea()
            VStack(spacing: 0) {
                WrappedTopBar(model: model, sound: model.sound)
                    .padding(.horizontal, 12)
                    .padding(.top, 6)
                WrappedSlideArea(model: model)
                WrappedBottomBar(model: model)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
            }
            .foregroundStyle(Color.white)
        }
        .statusBarHidden(true)
        .onAppear { model.begin() }
        .onDisappear { model.end() }
        .onChange(of: pressing) { _, p in model.holding = p }
        .onChange(of: scenePhase) { _, phase in model.scene(active: phase != .background) }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                model.tick()
            }
        }
    }

    private func pressGesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($pressing) { _, state, _ in state = true }
            .onChanged { v in
                if pressedAt == nil { pressedAt = v.time }
            }
            .onEnded { v in
                let held = v.time.timeIntervalSince(pressedAt ?? v.time)
                pressedAt = nil
                let dx = v.translation.width, dy = v.translation.height
                if abs(dx) > 50 && abs(dx) > abs(dy) {
                    if dx < 0 { model.next() } else { model.back() }
                } else if held < 0.3 && abs(dx) < 12 && abs(dy) < 12 {
                    if v.startLocation.x < width / 3 { model.back() } else { model.next() }
                }
            }
    }
}

private struct WrappedStoryBackdrop: View {
    @ObservedObject var model: WrappedStoryModel

    var body: some View {
        ZStack {
            WrappedBackground(kind: model.backdrop)
                .id(model.index)
                .transition(AnyTransition.opacity)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

private struct WrappedSlideArea: View {
    @ObservedObject var model: WrappedStoryModel

    var body: some View {
        GeometryReader { g in
            ZStack {
                WrappedSlideView(model: model, slide: model.slide, size: g.size)
                    .frame(width: g.size.width, height: g.size.height)
                    .allowsHitTesting(model.slide.interactive)
                    .id(model.index)
                    .transition(AnyTransition.asymmetric(
                        insertion: AnyTransition.opacity.combined(with: AnyTransition.scale(scale: 0.97)),
                        removal: AnyTransition.opacity
                    ))
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .environment(\.wrappedInk, model.ink)
    }
}

/// One slide's content, also used to draw shared pictures.
struct WrappedSlideView: View {
    @ObservedObject var model: WrappedStoryModel
    let slide: WrappedSlide
    let size: CGSize
    @Environment(\.wrappedStill) private var still

    var body: some View {
        let step = still ? 9 : model.step
        switch slide {
        case .intro, .opened, .firstSong, .minutesIntro, .minutes, .ageIntro, .listeningAge, .genresIntro, .genres, .soundIntro, .soundStatus:
            WrappedOpeningGroup(model: model, slide: slide, step: step, size: size)
        case .songsIntro, .song, .topSongs, .playlist, .playlistsIntro, .topPlaylists, .albumsIntro, .albumCrate, .topAlbums:
            WrappedSongsGroup(model: model, slide: slide, step: step, size: size)
        case .placeIntro, .place, .artistsIntro, .cardPack, .artistCards, .topArtist, .topArtists:
            WrappedMiddleGroup(model: model, slide: slide, step: step, size: size)
        case .twinIntro, .twin, .twinConnected, .twinPick, .timeMachineIntro, .year, .end, .summary, .party:
            WrappedClosingGroup(model: model, slide: slide, step: step, size: size)
        }
    }
}

private struct WrappedOpeningGroup: View {
    @ObservedObject var model: WrappedStoryModel
    let slide: WrappedSlide
    let step: Int
    let size: CGSize

    var body: some View {
        let d = model.data
        let genres = "You jumped between \(WrappedFormat.count(d.genreCount, "genre", "genres"))"
        switch slide {
        case .intro: WrappedIntroSlide(name: d.displayName, step: step, size: size)
        case .opened: WrappedOpenedSlide(count: model.openedCount ?? 0, step: step, size: size)
        case .firstSong: WrappedFirstSongSlide(data: d, step: step, size: size)
        case .minutesIntro: WrappedPairSlide(title: "You listened to a lot this year", then: "We kept a tally.", step: step)
        case .minutes: WrappedMinutesSlide(minutes: d.minutes, clock: model.clock)
        case .ageIntro: WrappedPairSlide(title: "How old are you really?", then: "Like, deep inside your eardrums?", step: step)
        case .listeningAge: WrappedListeningAgeSlide(age: d.listeningAge, step: step)
        case .genresIntro: WrappedPairSlide(title: genres, then: "Your ears must be tired.", step: step)
        case .genres: WrappedGenresSlide(model: model, step: step)
        case .soundIntro: WrappedSoundIntroSlide(step: step, size: size)
        case .soundStatus: WrappedSoundStatusSlide(status: d.soundStatus, step: step, size: size)
        default: EmptyView()
        }
    }
}

private struct WrappedSongsGroup: View {
    @ObservedObject var model: WrappedStoryModel
    let slide: WrappedSlide
    let step: Int
    let size: CGSize

    var body: some View {
        let d = model.data
        let songs = "\(WrappedFormat.count(max(d.uniqueTracks, d.topSongs.count), "song", "songs")) kept you company"
        let lists = "Speaking of playlists, you listened to \(WrappedFormat.n(d.playlistCount)) of them"
        switch slide {
        case .songsIntro: WrappedPairSlide(title: songs, then: "But one rose above them all. Cue the countdown.", step: step)
        case .song(let i):
            if let s = d.topSongs[wrappedSafe: i] { WrappedCountdownSlide(song: s, step: step) }
        case .topSongs: WrappedTopSongsSlide(songs: d.topSongs)
        case .playlist: WrappedPlaylistSlide(model: model, step: step, size: size)
        case .playlistsIntro: WrappedPairSlide(title: lists, then: "", step: step)
        case .topPlaylists: WrappedTopPlaylistsSlide(model: model, step: step, size: size)
        case .albumsIntro: WrappedAlbumsIntroSlide(data: d, step: step, size: size)
        case .albumCrate: WrappedAlbumCrateSlide(model: model, size: size)
        case .topAlbums: WrappedTopAlbumsSlide(albums: d.topAlbums, step: step, size: size)
        default: EmptyView()
        }
    }
}

private struct WrappedMiddleGroup: View {
    @ObservedObject var model: WrappedStoryModel
    let slide: WrappedSlide
    let step: Int
    let size: CGSize

    var body: some View {
        let d = model.data
        let artists = "You listened to \(WrappedFormat.count(max(d.uniqueArtists, d.topArtists.count), "artist", "artists"))"
        let sealed = "Your top \(min(5, d.topArtists.count)) are sealed inside."
        switch slide {
        case .placeIntro: WrappedPlaceIntroSlide(step: step, size: size)
        case .place: WrappedPlaceSlide(model: model, step: step)
        case .artistsIntro: WrappedPairSlide(title: artists, then: sealed, step: step)
        case .cardPack: WrappedCardPackSlide(model: model, size: size)
        case .artistCards: WrappedArtistCardsSlide(model: model, size: size)
        case .topArtist:
            if let a = d.topArtists.first { WrappedTopArtistSlide(artist: a, year: d.year, size: size) }
        case .topArtists: WrappedTopArtistsSlide(artists: d.topArtists, year: d.year, size: size)
        default: EmptyView()
        }
    }
}

private struct WrappedClosingGroup: View {
    @ObservedObject var model: WrappedStoryModel
    let slide: WrappedSlide
    let step: Int
    let size: CGSize

    var body: some View {
        let d = model.data
        let first = d.pastYears.first.map { String($0.year) } ?? "the past"
        let machine = "We built you a time machine. See you in \(first)."
        switch slide {
        case .twinIntro: WrappedPairSlide(title: "Don't freak out, but you have a twin", then: "Sonically speaking.", step: step)
        case .twin:
            if let t = d.twin { WrappedTwinSlide(twin: t, size: size) }
        case .twinConnected:
            if let t = d.twin { WrappedTwinConnectedSlide(twin: t, step: step) }
        case .twinPick:
            if let p = d.twin?.pick { WrappedTwinPickSlide(model: model, pick: p, step: step, size: size) }
        case .timeMachineIntro: WrappedPairSlide(title: "Oh, and one more thing", then: machine, step: step)
        case .year(let i): WrappedYearSlide(model: model, index: i, size: size)
        case .end: WrappedEndSlide(year: d.year, step: step)
        case .summary: WrappedSummarySlide(model: model, size: size)
        case .party: WrappedPartySlide(model: model, step: step)
        default: EmptyView()
        }
    }
}

// MARK: chrome

private struct WrappedTopBar: View {
    @ObservedObject var model: WrappedStoryModel
    @ObservedObject var sound: WrappedSound

    var body: some View {
        VStack(spacing: 8) {
            WrappedProgressBars(model: model)
                .allowsHitTesting(false)
            HStack(spacing: 8) {
                Button { model.close() } label: {
                    SynkIcon(SynkIcons.arrowLeft, size: 22, tint: Color.white, stroke: 2)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel("Close")
                Spacer(minLength: 0)
                WrappedNowPlaying(song: sound.song)
                    .allowsHitTesting(false)
                Spacer(minLength: 0)
                Button { sound.toggleMute() } label: {
                    Image(systemName: sound.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityLabel(sound.muted ? "Unmute" : "Mute")
            }
        }
    }
}

/// The song playing: its name in bold, then the artist lighter.
private struct WrappedNowPlaying: View {
    let song: WrappedSongRef?

    var body: some View {
        ZStack {
            if let s = song, !s.name.isEmpty {
                HStack(spacing: 5) {
                    Text(s.name).font(sans: 13, 700).lineLimit(1).layoutPriority(1)
                    if !s.artist.isEmpty {
                        Text(s.artist).font(sans: 13, 400).foregroundStyle(Color.white.opacity(0.75)).lineLimit(1)
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(Capsule().fill(Color.black.opacity(0.38)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                .id(s.key)
                .transition(AnyTransition.opacity)
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: 250)
        .animation(.easeInOut(duration: 0.3), value: song?.key)
    }
}

/// One bar per slide; the current one fills over the slide's time.
private struct WrappedProgressBars: View {
    @ObservedObject var model: WrappedStoryModel

    var body: some View {
        let count = model.slides.count
        let index = model.index
        let seconds = model.slide.seconds
        let lead = model.lead
        let fixed = model.waitFraction
        let clock = model.clock
        TimelineView(.animation) { ctx in
            let f: Double = seconds.map { max(0, min(1, (clock.elapsed(at: ctx.date) - lead) / max(0.1, $0))) } ?? fixed
            Canvas { g, size in
                let gap: CGFloat = 2
                let w = max(1, (size.width - gap * CGFloat(count - 1)) / CGFloat(max(1, count)))
                for i in 0..<count {
                    let x = CGFloat(i) * (w + gap)
                    let track = Path(roundedRect: CGRect(x: x, y: 0, width: w, height: size.height), cornerRadius: size.height / 2)
                    g.fill(track, with: .color(Color.white.opacity(0.3)))
                    let fill = i < index ? 1 : (i == index ? f : 0)
                    if fill > 0 {
                        let bar = Path(roundedRect: CGRect(x: x, y: 0, width: w * CGFloat(fill), height: size.height), cornerRadius: size.height / 2)
                        g.fill(bar, with: .color(Color.white))
                    }
                }
            }
        }
        .frame(height: 3)
    }
}

private struct WrappedBottomBar: View {
    @ObservedObject var model: WrappedStoryModel

    var body: some View {
        ZStack {
            if model.slide.share {
                WrappedSharePill(busy: model.sharing) { model.shareSlide() }
                    .transition(AnyTransition.opacity)
            }
            HStack {
                if model.slide.nextButton {
                    Button { model.next() } label: {
                        SynkIcon(SynkIcons.arrowLeft, size: 22, tint: Color.white, stroke: 2)
                            .rotationEffect(.degrees(180))
                            .frame(width: 52, height: 52)
                            .background(Circle().fill(Color.white.opacity(0.14)))
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.3), lineWidth: 1))
                            .contentShape(Circle())
                    }
                    .buttonStyle(PressStyle())
                    .accessibilityLabel("Next")
                }
                Spacer(minLength: 0)
            }
        }
        .frame(height: 60)
        .animation(.easeInOut(duration: 0.25), value: model.slide.share)
    }
}
