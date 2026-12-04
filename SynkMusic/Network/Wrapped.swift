import Foundation

// SYNK Wrapped: GET /api/wrapped, POST /api/wrapped/opened and /api/wrapped/playlist
// (web docs/wrapped.md, data version 3). Everything the server may leave out or send
// as null is optional, and lists skip entries they cannot read, so one odd value
// never loses the whole year.

struct WrappedResponse: Decodable {
    var year = 0
    var releaseAt: String?
    var status = ""
    var data: WrappedData?
    var link: String?
    var playlistId: String?
    var openedCount: Int?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        year = c.int("year"); releaseAt = c.strOrNil("releaseAt"); status = c.str("status")
        data = c.obj("data", WrappedData.self); link = c.nonEmpty("link")
        playlistId = c.nonEmpty("playlistId"); openedCount = c.intOrNil("openedCount")
        if year == 0 { year = data?.year ?? 0 }
        if data?.year == 0 { data?.year = year }
    }

    /// Home shows the entry only once it is out, or as an admin preview.
    var isOpen: Bool { (status == "ready" || status == "preview") && data != nil }
}

/// A song the story can play: the preview when there is one, else the library track.
struct WrappedSongRef: Decodable, Equatable {
    var name = ""
    var artist = ""
    var cover = ""
    var id: String?
    var preview: String?
    var start: Double = 0
    var plays = 0

    init(name: String = "", artist: String = "", cover: String = "") {
        self.name = name; self.artist = artist; self.cover = cover
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        name = c.str("name").trimmingCharacters(in: .whitespaces); artist = c.str("artist").trimmingCharacters(in: .whitespaces)
        cover = c.str("cover"); id = c.nonEmpty("id"); preview = c.nonEmpty("preview")
        start = max(0, c.double("start")); plays = c.int("plays")
        if !start.isFinite { start = 0 }
    }

    var key: String { "\(artist.lowercased())\u{1}\(name.lowercased())" }
    var isEmpty: Bool { name.isEmpty && preview == nil && id == nil }
    var playable: Bool { previewURL != nil || id != nil }

    var previewURL: URL? {
        guard let p = preview else { return nil }
        return URL(string: Covers.absolute(p))
    }

    /// The library stream as MP3, which AVPlayer can open over HTTP.
    var streamURL: URL? {
        guard let id, !id.isEmpty else { return nil }
        var c = URLComponents(string: API.site + "/api/stream")
        c?.queryItems = [URLQueryItem(name: "id", value: id), URLQueryItem(name: "quality", value: "320")]
        return c?.url.map { API.withSession($0) }
    }
}

struct WrappedData: Decodable {
    var version = 0
    var year = 0
    var displayName = ""
    var from: String?
    var to: String?
    var sources = WrappedSources()
    var minutes = 0
    var streams = 0
    var uniqueTracks = 0
    var uniqueArtists = 0
    var uniqueAlbums = 0
    var albumCount = 0
    var genreCount = 0
    var moodCount = 0
    var firstSong: WrappedFirstSong?
    var listeningAge: WrappedListeningAge?
    var topGenres: [WrappedGenre] = []
    var topGenre: String?
    var soundStatus: WrappedSoundStatus?
    var topSongs: [WrappedSong] = []
    var playlist: [WrappedPlaylistItem] = []
    var playlistCount = 0
    var topPlaylists: [WrappedTopPlaylist] = []
    var topAlbums: [WrappedAlbum] = []
    var listeningPlace: WrappedPlace?
    var topArtists: [WrappedArtist] = []
    var twin: WrappedTwin?
    var pastYears: [WrappedPastYear] = []
    var biggestDay: WrappedDay?
    var busiestMonth: WrappedMonth?
    var personality: WrappedPersonality?
    var soundtrack = WrappedSoundtrack()

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        version = c.int("version"); year = c.int("year")
        displayName = c.str("displayName").trimmingCharacters(in: .whitespaces)
        from = c.strOrNil("from"); to = c.strOrNil("to")
        sources = c.obj("sources", WrappedSources.self) ?? WrappedSources()
        minutes = max(0, c.int("minutes")); streams = max(0, c.int("streams"))
        uniqueTracks = max(0, c.int("uniqueTracks")); uniqueArtists = max(0, c.int("uniqueArtists"))
        uniqueAlbums = max(0, c.int("uniqueAlbums")); albumCount = max(0, c.int("albumCount"))
        moodCount = max(0, c.int("moodCount"))
        firstSong = c.obj("firstSong", WrappedFirstSong.self).flatMap { $0.song.name.isEmpty ? nil : $0 }
        listeningAge = c.obj("listeningAge", WrappedListeningAge.self).flatMap { ($0.age ?? 0) > 0 ? $0 : nil }
        topGenres = c.list("topGenres", WrappedGenre.self).filter { !$0.name.isEmpty }
        genreCount = max(c.int("genreCount"), topGenres.count)
        topGenre = c.nonEmpty("topGenre") ?? topGenres.first?.name
        soundStatus = c.obj("soundStatus", WrappedSoundStatus.self).flatMap { $0.title.isEmpty ? nil : $0 }
        // Older snapshots only have topTracks and topAlbum.
        topSongs = c.list("topSongs", WrappedSong.self)
        if topSongs.isEmpty { topSongs = c.list("topTracks", WrappedSong.self) }
        topSongs = WrappedData.ranked(topSongs.filter { !$0.song.name.isEmpty })
        playlist = c.list("playlist", WrappedPlaylistItem.self).filter { !$0.name.isEmpty }
        topPlaylists = WrappedData.ranked(c.list("topPlaylists", WrappedTopPlaylist.self).filter { !$0.name.isEmpty })
        playlistCount = max(c.int("playlistCount"), topPlaylists.count)
        topAlbums = c.list("topAlbums", WrappedAlbum.self)
        if topAlbums.isEmpty, let one = c.obj("topAlbum", WrappedAlbum.self) { topAlbums = [one] }
        topAlbums = WrappedData.ranked(topAlbums.filter { !$0.name.isEmpty })
        albumCount = max(albumCount, topAlbums.count)
        listeningPlace = c.obj("listeningPlace", WrappedPlace.self).flatMap { $0.title.isEmpty ? nil : $0 }
        topArtists = WrappedData.ranked(c.list("topArtists", WrappedArtist.self).filter { !$0.name.isEmpty })
        twin = c.obj("twin", WrappedTwin.self).flatMap { $0.isEmpty ? nil : $0 }
        pastYears = c.list("pastYears", WrappedPastYear.self)
            .filter { $0.year > 0 && !($0.artist.isEmpty && $0.line.isEmpty) }
            .sorted { $0.year < $1.year }
        biggestDay = c.obj("biggestDay", WrappedDay.self).flatMap { $0.date.isEmpty ? nil : $0 }
        busiestMonth = c.obj("busiestMonth", WrappedMonth.self).flatMap { $0.month.isEmpty ? nil : $0 }
        personality = c.obj("personality", WrappedPersonality.self).flatMap { $0.title.isEmpty ? nil : $0 }
        soundtrack = c.obj("soundtrack", WrappedSoundtrack.self) ?? WrappedSoundtrack()
    }

    private static func ranked<T: WrappedRanked>(_ list: [T]) -> [T] {
        var out = list
        for i in out.indices where out[i].rank <= 0 { out[i].rank = i + 1 }
        return out.sorted { $0.rank < $1.rank }
    }
}

protocol WrappedRanked { var rank: Int { get set } }

struct WrappedSources: Decodable {
    var synkFrom: String?
    var lastfmUser: String?
    var lastfmPlays = 0

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        synkFrom = c.strOrNil("synkFrom"); lastfmUser = c.nonEmpty("lastfmUser"); lastfmPlays = c.int("lastfmPlays")
    }
}

struct WrappedFirstSong: Decodable {
    var song = WrappedSongRef()
    var playedAt: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        song = (try? WrappedSongRef(from: decoder)) ?? WrappedSongRef()
        playedAt = c.strOrNil("playedAt")
    }
}

struct WrappedListeningAge: Decodable {
    var age: Int?
    var peakYear: Int?
    var era: String?
    var line: String?
    var song: WrappedSongRef?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        age = c.intOrNil("age"); peakYear = c.intOrNil("peakYear"); era = c.nonEmpty("era")
        line = c.nonEmpty("line"); song = c.songRef("song")
    }
}

struct WrappedGenre: Decodable {
    var name = ""
    var song: WrappedSongRef?

    init(from decoder: Decoder) throws {
        if let s = try? decoder.singleValueContainer().decode(String.self) {
            name = s.trimmingCharacters(in: .whitespaces)
            return
        }
        let c = try decoder.container(keyedBy: AnyKey.self)
        name = c.str("name").trimmingCharacters(in: .whitespaces); song = c.songRef("song")
    }
}

struct WrappedSoundStatus: Decodable {
    var title = ""
    var line: String?
    var moods: [String] = []
    var song: WrappedSongRef?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        title = c.str("title").trimmingCharacters(in: .whitespaces); line = c.nonEmpty("line")
        moods = c.list("moods", String.self).filter { !$0.isEmpty }; song = c.songRef("song")
    }
}

struct WrappedSong: Decodable, WrappedRanked {
    var rank = 0
    var song = WrappedSongRef()
    var album = ""
    var plays = 0
    var minutes = 0
    var firstPlayed: String?
    var firstMonth: String?
    var firstWeekPlays = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        song = (try? WrappedSongRef(from: decoder)) ?? WrappedSongRef()
        rank = c.int("rank"); album = c.str("album"); plays = c.int("plays"); minutes = c.int("minutes")
        firstPlayed = c.strOrNil("firstPlayed"); firstMonth = c.nonEmpty("firstMonth"); firstWeekPlays = c.int("firstWeekPlays")
    }

    var name: String { song.name }
    var artist: String { song.artist }
    var cover: String { song.cover }
}

struct WrappedPlaylistItem: Decodable {
    var id: String?
    var name = ""
    var artist = ""
    var album = ""
    var cover = ""
    var durationMs = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        id = c.nonEmpty("id"); name = c.str("name"); artist = c.str("artist"); album = c.str("album")
        cover = c.str("cover"); durationMs = c.int("durationMs")
    }
}

struct WrappedTopPlaylist: Decodable, WrappedRanked {
    var rank = 0
    var id: String?
    var name = ""
    var cover = ""
    var plays = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        rank = c.int("rank"); id = c.nonEmpty("id"); name = c.str("name"); cover = c.str("cover"); plays = c.int("plays")
    }
}

struct WrappedAlbum: Decodable, WrappedRanked {
    var rank = 0
    var name = ""
    var artist = ""
    var cover = ""
    var plays = 0
    var minutes = 0
    var days = 0
    var song: WrappedSongRef?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        rank = c.int("rank"); name = c.str("name"); artist = c.str("artist"); cover = c.str("cover")
        plays = c.int("plays"); minutes = c.int("minutes"); days = c.int("days"); song = c.songRef("song")
    }
}

struct WrappedPlace: Decodable {
    var kind = ""
    var title = ""
    var line: String?
    var songs: [WrappedSongRef] = []

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        kind = c.str("kind").lowercased(); title = c.str("title").trimmingCharacters(in: .whitespaces)
        line = c.nonEmpty("line"); songs = c.list("songs", WrappedSongRef.self).filter { !$0.name.isEmpty }
    }
}

struct WrappedArtist: Decodable, WrappedRanked {
    var rank = 0
    var name = ""
    var artistId: String?
    var libraryId: String?
    var image = ""
    var plays = 0
    var minutes = 0
    var days = 0
    var tracks = 0
    var firstPlayed: String?
    var topSong: String?
    var song: WrappedSongRef?
    var power: Int?
    var fanRatio: Double?
    var synkRank: WrappedSynkRank?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        rank = c.int("rank"); name = c.str("name"); artistId = c.nonEmpty("artistId"); libraryId = c.nonEmpty("libraryId")
        image = c.str("image"); plays = c.int("plays"); minutes = c.int("minutes"); days = c.int("days")
        tracks = c.int("tracks"); firstPlayed = c.strOrNil("firstPlayed"); topSong = c.nonEmpty("topSong")
        song = c.songRef("song"); power = c.intOrNil("power")
        fanRatio = c.doubleOrNil("fanRatio").flatMap { $0 > 0 ? $0 : nil }
        synkRank = c.obj("synkRank", WrappedSynkRank.self).flatMap { $0.rank > 0 && $0.of > 0 ? $0 : nil }
    }
}

struct WrappedSynkRank: Decodable {
    var rank = 0
    var of = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        rank = c.int("rank"); of = c.int("of")
    }
}

struct WrappedTwin: Decodable {
    var listensAt: String?
    var joined: String?
    var age: Int?
    var topGenre: String?
    var sharedGenre: String?
    var bridge: [String] = []
    var sharedSong: WrappedSongRef?
    var pick: WrappedSongRef?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        listensAt = c.nonEmpty("listensAt"); joined = c.nonEmpty("joined")
        age = c.intOrNil("age").flatMap { $0 > 0 ? $0 : nil }
        topGenre = c.nonEmpty("topGenre"); sharedGenre = c.nonEmpty("sharedGenre")
        bridge = c.list("bridge", String.self).filter { !$0.isEmpty }
        sharedSong = c.songRef("sharedSong"); pick = c.songRef("pick")
    }

    var isEmpty: Bool { listensAt == nil && joined == nil && age == nil && topGenre == nil && !hasConnection }
    var hasConnection: Bool { bridge.count >= 2 || sharedGenre != nil || sharedSong != nil }
}

struct WrappedPastYear: Decodable {
    var year = 0
    var kind = "artist"
    var artist = ""
    var image = ""
    var plays = 0
    var track: String?
    var album: String?
    var cover = ""
    var line = ""
    var song: WrappedSongRef?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        year = c.int("year"); kind = c.nonEmpty("kind")?.lowercased() ?? "artist"; artist = c.str("artist")
        image = c.str("image"); plays = c.int("plays"); track = c.nonEmpty("track"); album = c.nonEmpty("album")
        cover = c.str("cover"); line = c.str("line").trimmingCharacters(in: .whitespaces); song = c.songRef("song")
    }

    /// Album years show the square sleeve; the others the round artist photo.
    var isAlbum: Bool { kind == "album" }
    var picture: String { isAlbum ? (cover.isEmpty ? image : cover) : (image.isEmpty ? cover : image) }
}

struct WrappedDay: Decodable {
    var date = ""
    var streams = 0
    var minutes = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        date = c.str("date"); streams = c.int("streams"); minutes = c.int("minutes")
    }
}

struct WrappedMonth: Decodable {
    var month = ""
    var minutes = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        month = c.str("month"); minutes = c.int("minutes")
    }
}

struct WrappedPersonality: Decodable {
    var title = ""
    var blurb = ""

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        title = c.str("title"); blurb = c.str("blurb")
    }
}

struct WrappedSoundtrack: Decodable {
    var intro: WrappedSongRef?
    var minutes: WrappedSongRef?
    var countdown: WrappedSongRef?
    var playlists: WrappedSongRef?
    var albums: WrappedSongRef?
    var artists: WrappedSongRef?
    var twin: WrappedSongRef?
    var timeMachine: WrappedSongRef?
    var end: WrappedSongRef?
    var summary: WrappedSongRef?

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        intro = c.songRef("intro"); minutes = c.songRef("minutes"); countdown = c.songRef("countdown")
        playlists = c.songRef("playlists"); albums = c.songRef("albums"); artists = c.songRef("artists")
        twin = c.songRef("twin"); timeMachine = c.songRef("timeMachine"); end = c.songRef("end"); summary = c.songRef("summary")
    }
}

struct WrappedPlaylistResult: Decodable {
    var playlistId = ""
    var name = ""
    var trackCount = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        playlistId = c.str("playlistId"); name = c.str("name"); trackCount = c.int("trackCount")
    }
}

struct WrappedOpenedResult: Decodable {
    var openedCount: Int?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        openedCount = c.intOrNil("openedCount")
    }
}

extension KeyedDecodingContainer where K == AnyKey {
    fileprivate func nonEmpty(_ k: String) -> String? {
        guard let s = strOrNil(k)?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty, s != "null" else { return nil }
        return s
    }

    fileprivate func doubleOrNil(_ k: String) -> Double? {
        let key = AnyKey(k)
        if let v = try? decodeIfPresent(Double.self, forKey: key), v.isFinite { return v }
        if let s = try? decodeIfPresent(String.self, forKey: key), let v = Double(s), v.isFinite { return v }
        return nil
    }

    fileprivate func songRef(_ k: String) -> WrappedSongRef? {
        guard let s = obj(k, WrappedSongRef.self), !s.isEmpty else { return nil }
        return s
    }
}

extension API {
    func wrapped(year: Int? = nil) async throws -> WrappedResponse {
        try await get("wrapped", ["year": year.map { String($0) }])
    }

    /// Counts this user in "people have opened their SYNK Wrapped".
    func wrappedOpened(year: Int) async throws -> Int? {
        let r: WrappedOpenedResult = try await send("wrapped/opened", body: ["year": year])
        return r.openedCount
    }

    /// Saves (or refreshes) "Your Top Songs {year}" in the library.
    func saveWrappedPlaylist(year: Int) async throws -> WrappedPlaylistResult {
        try await send("wrapped/playlist", body: ["year": year])
    }
}

/// Numbers with thousands separators and dates in UK time, as every app shows them.
enum WrappedFormat {
    private static let london = TimeZone(identifier: "Europe/London") ?? .current
    private static let utc = TimeZone(identifier: "UTC") ?? .current
    private static let gb = Locale(identifier: "en_GB")

    private static let numbers: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = gb
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f
    }()

    private static let decimals: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = gb
        f.numberStyle = .decimal
        f.maximumFractionDigits = 1
        f.minimumFractionDigits = 0
        return f
    }()

    static func n(_ v: Int) -> String { numbers.string(from: NSNumber(value: v)) ?? String(v) }

    /// "828 songs", or "1 song".
    static func count(_ v: Int, _ one: String, _ many: String) -> String { v == 1 ? "1 \(one)" : "\(n(v)) \(many)" }

    /// 9.4 as "9.4", 3.0 as "3".
    static func ratio(_ v: Double) -> String { decimals.string(from: NSNumber(value: v)) ?? String(v) }

    static func date(_ iso: String?) -> Date? {
        guard let iso, !iso.isEmpty else { return nil }
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: iso) { return d }
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: iso)
    }

    /// `format` in Europe/London, e.g. "d MMMM" or "HH:mm".
    static func uk(_ d: Date, _ format: String) -> String {
        let f = DateFormatter()
        f.locale = gb
        f.timeZone = london
        f.dateFormat = format
        return f.string(from: d)
    }

    /// "2026-11-14" as "Saturday 14 November".
    static func day(_ ymd: String) -> String {
        let p = DateFormatter()
        p.locale = Locale(identifier: "en_US_POSIX")
        p.timeZone = utc
        p.dateFormat = "yyyy-MM-dd"
        guard let d = p.date(from: String(ymd.prefix(10))) else { return ymd }
        let f = DateFormatter()
        f.locale = gb
        f.timeZone = utc
        f.dateFormat = "EEEE d MMMM"
        return f.string(from: d)
    }
}
