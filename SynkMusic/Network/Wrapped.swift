import Foundation

// SYNK Wrapped: GET /api/wrapped and POST /api/wrapped/playlist (web docs/wrapped.md).
// Anything the server may leave out or send as null is optional, and lists skip
// entries they cannot read, so one odd value never loses the whole year.

struct WrappedResponse: Decodable {
    var year = 0
    var releaseAt: String?
    var status = ""
    var data: WrappedData?
    var link: String?
    var playlistId: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        year = c.int("year"); releaseAt = c.strOrNil("releaseAt"); status = c.str("status")
        data = c.obj("data", WrappedData.self); link = c.strOrNil("link").flatMap { $0.isEmpty ? nil : $0 }
        playlistId = c.strOrNil("playlistId").flatMap { $0.isEmpty ? nil : $0 }
        if year == 0 { year = data?.year ?? 0 }
        if data?.year == 0 { data?.year = year }
    }

    /// Home shows the entry only once it is out, or as an admin preview.
    var isOpen: Bool { (status == "ready" || status == "preview") && data != nil }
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
    var genreCount = 0
    var topGenres: [String] = []
    var topGenre: String?
    var firstSong: WrappedFirstSong?
    var listeningAge: WrappedListeningAge?
    var topSongs: [WrappedSong] = []
    var playlist: [WrappedPlaylistItem] = []
    var topArtists: [WrappedArtist] = []
    var topAlbums: [WrappedAlbum] = []
    var pastYears: [WrappedPastYear] = []
    var biggestDay: WrappedDay?
    var busiestMonth: WrappedMonth?
    var personality: WrappedPersonality?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        version = c.int("version"); year = c.int("year")
        displayName = c.str("displayName").trimmingCharacters(in: .whitespaces)
        if displayName.isEmpty { displayName = "You" }
        from = c.strOrNil("from"); to = c.strOrNil("to")
        sources = c.obj("sources", WrappedSources.self) ?? WrappedSources()
        minutes = c.int("minutes"); streams = c.int("streams")
        uniqueTracks = c.int("uniqueTracks"); uniqueArtists = c.int("uniqueArtists"); uniqueAlbums = c.int("uniqueAlbums")
        topGenres = c.list("topGenres", String.self).filter { !$0.isEmpty }
        genreCount = c.int("genreCount")
        if genreCount < topGenres.count { genreCount = topGenres.count }
        topGenre = c.strOrNil("topGenre").flatMap { $0.isEmpty ? nil : $0 } ?? topGenres.first
        firstSong = c.obj("firstSong", WrappedFirstSong.self).flatMap { $0.name.isEmpty ? nil : $0 }
        listeningAge = c.obj("listeningAge", WrappedListeningAge.self).flatMap { ($0.age ?? 0) > 0 ? $0 : nil }
        // Older snapshots only have topTracks and topAlbum.
        topSongs = c.list("topSongs", WrappedSong.self)
        if topSongs.isEmpty { topSongs = c.list("topTracks", WrappedSong.self) }
        topSongs = WrappedData.ranked(topSongs.filter { !$0.name.isEmpty })
        playlist = c.list("playlist", WrappedPlaylistItem.self)
        topArtists = WrappedData.ranked(c.list("topArtists", WrappedArtist.self).filter { !$0.name.isEmpty })
        topAlbums = c.list("topAlbums", WrappedAlbum.self)
        if topAlbums.isEmpty, let one = c.obj("topAlbum", WrappedAlbum.self) { topAlbums = [one] }
        topAlbums = WrappedData.ranked(topAlbums.filter { !$0.name.isEmpty })
        pastYears = c.list("pastYears", WrappedPastYear.self).filter { $0.year > 0 && !$0.artist.isEmpty }.sorted { $0.year < $1.year }
        biggestDay = c.obj("biggestDay", WrappedDay.self).flatMap { $0.date.isEmpty ? nil : $0 }
        busiestMonth = c.obj("busiestMonth", WrappedMonth.self).flatMap { $0.month.isEmpty ? nil : $0 }
        personality = c.obj("personality", WrappedPersonality.self).flatMap { $0.title.isEmpty ? nil : $0 }
    }

    private static func ranked<T: WrappedRanked>(_ list: [T]) -> [T] {
        var out = list
        for i in out.indices where out[i].rank <= 0 { out[i].rank = i + 1 }
        return out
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
        synkFrom = c.strOrNil("synkFrom"); lastfmUser = c.strOrNil("lastfmUser"); lastfmPlays = c.int("lastfmPlays")
    }
}

struct WrappedFirstSong: Decodable {
    var name = ""
    var artist = ""
    var cover = ""
    var playedAt: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        name = c.str("name"); artist = c.str("artist"); cover = c.str("cover"); playedAt = c.strOrNil("playedAt")
    }
}

struct WrappedListeningAge: Decodable {
    var age: Int?
    var peakYear: Int?
    var era: String?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        age = c.intOrNil("age"); peakYear = c.intOrNil("peakYear"); era = c.strOrNil("era").flatMap { $0.isEmpty ? nil : $0 }
    }
}

struct WrappedSong: Decodable, WrappedRanked {
    var rank = 0
    var id: String?
    var trackId: String?
    var name = ""
    var artist = ""
    var album = ""
    var cover = ""
    var plays = 0
    var minutes = 0
    var firstPlayed: String?
    var firstMonth: String?
    var firstWeekPlays = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        rank = c.int("rank"); id = c.strOrNil("id"); trackId = c.strOrNil("trackId")
        name = c.str("name"); artist = c.str("artist"); album = c.str("album"); cover = c.str("cover")
        plays = c.int("plays"); minutes = c.int("minutes"); firstPlayed = c.strOrNil("firstPlayed")
        firstMonth = c.strOrNil("firstMonth").flatMap { $0.isEmpty ? nil : $0 }; firstWeekPlays = c.int("firstWeekPlays")
    }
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
        id = c.strOrNil("id"); name = c.str("name"); artist = c.str("artist"); album = c.str("album")
        cover = c.str("cover"); durationMs = c.int("durationMs")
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

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        rank = c.int("rank"); name = c.str("name"); artistId = c.strOrNil("artistId"); libraryId = c.strOrNil("libraryId")
        image = c.str("image"); plays = c.int("plays"); minutes = c.int("minutes"); days = c.int("days")
        tracks = c.int("tracks"); firstPlayed = c.strOrNil("firstPlayed")
        topSong = c.strOrNil("topSong").flatMap { $0.isEmpty ? nil : $0 }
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

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        rank = c.int("rank"); name = c.str("name"); artist = c.str("artist"); cover = c.str("cover")
        plays = c.int("plays"); minutes = c.int("minutes"); days = c.int("days")
    }
}

struct WrappedPastYear: Decodable {
    var year = 0
    var artist = ""
    var image = ""
    var plays = 0
    var track: String?
    var trackPlays = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        year = c.int("year"); artist = c.str("artist"); image = c.str("image"); plays = c.int("plays")
        track = c.strOrNil("track").flatMap { $0.isEmpty ? nil : $0 }; trackPlays = c.int("trackPlays")
    }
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

struct WrappedPlaylistResult: Decodable {
    var playlistId = ""
    var name = ""
    var trackCount = 0

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        playlistId = c.str("playlistId"); name = c.str("name"); trackCount = c.int("trackCount")
    }
}

extension API {
    func wrapped(year: Int? = nil) async throws -> WrappedResponse {
        try await get("wrapped", ["year": year.map { String($0) }])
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

    static func n(_ v: Int) -> String { numbers.string(from: NSNumber(value: v)) ?? String(v) }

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
