import Foundation

// Music that is not on SYNK yet (the Deezer and Apple Music catalogue) and the
// requests to add it, the same API as the website (lib/catalog.ts).

enum Catalog {
    static let groups = [("Albums", "album"), ("EPs", "ep"), ("Singles", "single"), ("Compilations", "compilation")]

    /// Catalogue art resized by the server to `px` pixels.
    static func sized(_ src: String, _ px: Int) -> String {
        src.hasPrefix("/api/catalog/art") ? "\(src)&size=\(px)" : src
    }

    static func kindLabel(_ kind: String) -> String {
        switch kind {
        case "single": return "Single"
        case "ep": return "EP"
        case "compilation": return "Compilation"
        case "track": return "Song"
        case "artist": return "Artist"
        default: return "Album"
        }
    }

    /// "2019-09-06" as "6 September 2019".
    static func longDate(_ s: String) -> String? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd"
        guard s.count >= 10, let d = f.date(from: String(s.prefix(10))) else { return nil }
        f.dateFormat = "d MMMM yyyy"
        return f.string(from: d)
    }
}

struct CatalogArtist: Decodable, Hashable {
    var id = ""
    var name = ""
    var image = ""
    var inLibrary = false
    /// The library artist's hash, for the library artist page.
    var libraryId = ""
    var requested = false

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        id = c.str("id"); name = c.str("name"); image = c.str("image")
        inLibrary = c.bool("inLibrary"); libraryId = c.str("libraryId"); requested = c.bool("requested")
    }
}

struct CatalogAlbum: Decodable, Hashable {
    var id = ""
    var title = ""
    var artist = ""
    var artistId = ""
    var cover = ""
    var releaseDate = ""
    var recordType = "album"
    var trackCount = 0
    var explicit = false
    var label = ""
    var inLibrary = false
    /// The library album (lb...) when some or all of it is on SYNK.
    var libraryId = ""
    var requested = false

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        id = c.str("id"); title = c.str("title"); artist = c.str("artist"); artistId = c.str("artistId")
        cover = c.str("cover"); releaseDate = c.str("releaseDate"); recordType = c.str("recordType", "album")
        trackCount = c.int("trackCount"); explicit = c.bool("explicit"); label = c.str("label")
        inLibrary = c.bool("inLibrary"); libraryId = c.str("libraryId"); requested = c.bool("requested")
    }

    var kind: String { Catalog.kindLabel(recordType) }
    var year: String { String(releaseDate.prefix(4)) }
    /// "EP, 2019", or "girl in red, 2019" with the artist.
    func facts(withArtist: Bool) -> String {
        [withArtist ? artist : kind, year].filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

struct CatalogTrack: Decodable, Hashable {
    var id = ""
    var title = ""
    var artist = ""
    var artistId = ""
    var album = ""
    var albumId = ""
    var cover = ""
    var duration = 0
    var durationMs = 0
    var trackNumber = 0
    var explicit = false
    var inLibrary = false
    var libraryId = ""
    var libraryAlbumId = ""
    var requested = false

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        id = c.str("id"); title = c.str("title"); artist = c.str("artist"); artistId = c.str("artistId")
        album = c.str("album"); albumId = c.str("albumId"); cover = c.str("cover")
        duration = c.int("duration"); durationMs = c.int("durationMs"); trackNumber = c.int("trackNumber")
        explicit = c.bool("explicit"); inLibrary = c.bool("inLibrary"); libraryId = c.str("libraryId")
        libraryAlbumId = c.str("libraryAlbumId"); requested = c.bool("requested")
    }

    var durationSeconds: Int { duration > 0 ? duration : durationMs / 1000 }
}

struct CatalogResults: Decodable {
    var artists: [CatalogArtist] = []
    var albums: [CatalogAlbum] = []
    var tracks: [CatalogTrack] = []

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        artists = c.list("artists", CatalogArtist.self); albums = c.list("albums", CatalogAlbum.self)
        tracks = c.list("tracks", CatalogTrack.self)
    }
}

struct CatalogArtistPage: Decodable {
    var artist = CatalogArtist()
    var releases: [CatalogAlbum] = []

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        artist = c.obj("artist", CatalogArtist.self) ?? CatalogArtist(); releases = c.list("releases", CatalogAlbum.self)
    }
}

struct CatalogAlbumPage: Decodable {
    var album = CatalogAlbum()
    var tracks: [CatalogTrack] = []

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        album = c.obj("album", CatalogAlbum.self) ?? CatalogAlbum(); tracks = c.list("tracks", CatalogTrack.self)
    }
}

struct MusicRequest: Decodable, Hashable {
    var id = ""
    var kind = "album"
    var catalogId = ""
    var title = ""
    var artist = ""
    var cover = ""
    var recordType = ""
    /// open, added or declined.
    var status = "open"

    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: AnyKey.self)
        id = c.str("id"); kind = c.str("kind", "album"); catalogId = c.str("catalogId"); title = c.str("title")
        artist = c.str("artist"); cover = c.str("cover"); recordType = c.str("recordType"); status = c.str("status", "open")
    }

    /// "EP by girl in red", "Song by sombr", "Artist".
    var subtitle: String {
        let what = Catalog.kindLabel(kind == "album" ? recordType : kind)
        return kind != "artist" && !artist.isEmpty ? "\(what) by \(artist)" : what
    }

    var statusLabel: String {
        switch status {
        case "added": return "Added"
        case "declined": return "Not added"
        default: return "Waiting"
        }
    }
}

extension API {
    func catalogSearch(_ q: String) async throws -> CatalogResults { try await get("catalog/search", ["q": q, "limit": "12"]) }
    func catalogArtist(name: String) async throws -> CatalogArtistPage { try await get("catalog/artist", ["name": name]) }
    func catalogArtist(id: String) async throws -> CatalogArtistPage { try await get("catalog/artist", ["id": id]) }
    func catalogAlbum(_ id: String) async throws -> CatalogAlbumPage { try await get("catalog/album/\(id)") }

    func musicRequests() async throws -> [MusicRequest] { try await list("requests", key: "requests") }
    /// Asks for an album, song or artist to be added. `created` is false when it
    /// was already requested and your name was added to it.
    func requestMusic(kind: String, id: String) async throws -> (request: MusicRequest, created: Bool) {
        struct R: Decodable {
            var request = MusicRequest(); var created = false
            init(from decoder: Decoder) throws {
                let c = try decoder.container(keyedBy: AnyKey.self)
                request = c.obj("request", MusicRequest.self) ?? MusicRequest(); created = c.bool("created")
            }
        }
        let r: R = try await send("requests", body: ["kind": kind, "id": id])
        return (r.request, r.created)
    }
}
