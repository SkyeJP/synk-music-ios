import SwiftUI

// Music that is not on SYNK yet, as on the phone site (components/m/catalog.tsx):
// catalogue rows, the catalogue artist and album pages, and your requests.

extension CatalogAlbum {
    /// The library album once it is all on SYNK, otherwise the catalogue page.
    var route: Route { inLibrary && !libraryId.isEmpty ? .album(libraryId) : .catalogAlbum(id) }
}

extension CatalogArtist {
    var route: Route { inLibrary && !libraryId.isEmpty ? .artist(libraryId) : .catalogArtist(id) }
}

private struct ExplicitMark: View {
    var body: some View {
        Text("E").font(sans: 9, 700).foregroundStyle(.black).padding(.horizontal, 3)
            .background(RoundedRectangle(cornerRadius: 2).fill(Theme.fg.opacity(0.55)))
    }
}

/// A catalogue song: artwork (or its number on an album page), title, and
/// Request, or On SYNK when the library has it.
struct CatalogTrackRow: View {
    let track: CatalogTrack
    var numbered = false
    /// The whole album has been requested, so the song needs no button of its own.
    var covered = false
    @Environment(\.navigate) private var navigate

    var body: some View {
        HStack(spacing: 0) {
            if numbered {
                Text(track.trackNumber > 0 ? "\(track.trackNumber)" : "").font(sans: 14).foregroundStyle(Theme.faint)
                    .frame(width: 30, alignment: .leading)
            } else {
                Artwork(url: Catalog.sized(track.cover, 120), radius: 8).frame(width: 48, height: 48)
                Spacer().frame(width: 12)
            }
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(track.title).font(sans: 16).foregroundStyle(track.inLibrary ? Theme.fg : Theme.fg.opacity(0.75)).lineLimit(1)
                    if track.explicit { ExplicitMark() }
                }
                if !numbered {
                    Text(track.artist).font(sans: 13).foregroundStyle(Theme.fg.opacity(0.55)).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if numbered && track.durationSeconds > 0 {
                Text(Format.time(track.durationSeconds)).monospacedDigit().font(sans: 14).foregroundStyle(Theme.faint)
                    .padding(.trailing, 12)
            }
            if track.inLibrary {
                onSynk
            } else if !covered {
                RequestButton(kind: "track", id: track.id, requested: track.requested)
            }
        }
        .frame(minHeight: 32)
        .padding(.vertical, numbered ? 9 : 7)
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
        .onTapGesture { if !numbered && !track.albumId.isEmpty { navigate(.catalogAlbum(track.albumId)) } }
        .hairline(numbered ? 46 : 76)
    }

    @ViewBuilder private var onSynk: some View {
        if track.libraryAlbumId.isEmpty {
            Text("On SYNK").font(sans: 13, 700).foregroundStyle(Theme.muted)
        } else {
            Button { navigate(.album(track.libraryAlbumId)) } label: {
                Text("On SYNK").font(sans: 13, 700).foregroundStyle(Theme.fg)
                    .padding(.horizontal, 12).frame(height: 32)
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
        }
    }
}

/// A catalogue release: cover, title, "Single, 2024" and Request.
struct CatalogReleaseRow: View {
    let album: CatalogAlbum
    var withArtist = false
    @Environment(\.navigate) private var navigate

    var body: some View {
        let partly = !album.inLibrary && !album.libraryId.isEmpty
        HStack(spacing: 12) {
            Artwork(url: Catalog.sized(album.cover, 160), radius: 8).frame(width: 56, height: 56)
                .opacity(album.inLibrary ? 1 : 0.7)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(album.title).font(sans: 16).foregroundStyle(Theme.fg).lineLimit(1)
                    if album.explicit { ExplicitMark() }
                }
                Text(album.facts(withArtist: withArtist) + (partly ? ", partly on SYNK" : ""))
                    .font(sans: 13).foregroundStyle(Theme.fg.opacity(0.55)).lineLimit(1)
            }
            Spacer(minLength: 8)
            if !album.inLibrary {
                RequestButton(kind: "album", id: album.id, requested: album.requested)
            }
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
        .onTapGesture { navigate(album.route) }
        .hairline(84)
    }
}

/// Releases under Albums, EPs, Singles and Compilations headings.
struct CatalogReleaseGroups: View {
    let releases: [CatalogAlbum]
    /// After each heading, as in "Singles Not on SYNK Yet".
    var suffix = ""

    var body: some View {
        ForEach(Catalog.groups, id: \.0) { heading, type in
            let list = releases.filter { $0.recordType == type }
            if !list.isEmpty {
                SectionHead(heading + suffix)
                ForEach(Array(list.enumerated()), id: \.offset) { _, a in
                    CatalogReleaseRow(album: a)
                }
            }
        }
    }
}

// MARK: catalogue artist

/// An artist that is not on SYNK yet: photo, Request artist and the discography.
/// Opens the library artist instead once the artist is on SYNK.
struct CatalogArtistView: View {
    let id: String
    @State private var data: CatalogArtistPage?
    @State private var failed = false

    var body: some View {
        Group {
            if let p = data {
                if p.artist.inLibrary && !p.artist.libraryId.isEmpty {
                    ArtistView(id: p.artist.libraryId)
                } else {
                    content(p)
                }
            } else if failed {
                Text("This artist could not be found.").font(sans: 15).foregroundStyle(Theme.fg.opacity(0.55))
                    .frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.ink)
            } else {
                Loading().frame(maxHeight: .infinity).background(Theme.ink)
            }
        }
        .task {
            if data != nil { return }
            if let p = try? await API.shared.catalogArtist(id: id) { data = p } else if !Task.isCancelled { failed = true }
        }
    }

    private func content(_ p: CatalogArtistPage) -> some View {
        let count = p.releases.count
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero(p.artist)
                HStack(spacing: 12) {
                    Text(count > 0 ? "Not on SYNK yet, \(Format.plural(count, "release", "releases"))" : "Not on SYNK yet")
                        .font(sans: 14).foregroundStyle(Theme.fg.opacity(0.55))
                    Spacer(minLength: 8)
                    RequestButton(kind: "artist", id: p.artist.id, requested: p.artist.requested, size: .medium,
                                  label: "Request artist", quiet: false)
                }
                .padding(.horizontal, 16).padding(.top, 16)
                CatalogReleaseGroups(releases: p.releases)
            }
            .padding(.bottom, 24)
        }
        .background(Theme.ink)
        .ignoresSafeArea(edges: .top)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Full-width square photo with the name over it, like the library artist page.
    private func hero(_ a: CatalogArtist) -> some View {
        let w = UIScreen.main.bounds.width
        return ZStack(alignment: .bottom) {
            Color.white.opacity(0.06)
            if !a.image.isEmpty { RemoteImage(url: Catalog.sized(a.image, 800)) }
            Text(a.name).font(display: 34, 700).foregroundStyle(Theme.fg).lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16).padding(.bottom, 16).padding(.top, 80)
                .background(LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .top, endPoint: .bottom))
        }
        .frame(width: w, height: w)
        .clipped()
    }
}

// MARK: catalogue album

/// An album that is not (all) on SYNK yet: Request album, how much of it is on
/// SYNK, and its songs. Opens the library album instead once it is all on SYNK.
struct CatalogAlbumView: View {
    let id: String
    @State private var data: CatalogAlbumPage?
    @State private var failed = false
    @ObservedObject private var requests = RequestStore.shared
    @Environment(\.navigate) private var navigate

    var body: some View {
        Group {
            if let p = data {
                if p.album.inLibrary && !p.album.libraryId.isEmpty {
                    AlbumView(id: p.album.libraryId)
                } else {
                    content(p)
                }
            } else if failed {
                Text("This album could not be found.").font(sans: 15).foregroundStyle(Theme.fg.opacity(0.55))
                    .frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.ink)
            } else {
                Loading().frame(maxHeight: .infinity).background(Theme.ink)
            }
        }
        .task {
            if data != nil { return }
            if let p = try? await API.shared.catalogAlbum(id) { data = p } else if !Task.isCancelled { failed = true }
        }
    }

    private func content(_ p: CatalogAlbumPage) -> some View {
        let a = p.album
        let have = p.tracks.filter { $0.inLibrary }.count
        let covered = a.requested || requests.isRequested("album", a.id)
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                CollectionTop(cover: Catalog.sized(a.cover, 600), title: a.title, artist: a.artist, onArtist: artistAction(a),
                              meta: a.facts(withArtist: false), tracks: [])
                VStack(spacing: 10) {
                    RequestButton(kind: "album", id: a.id, requested: a.requested, size: .large,
                                  label: "Request \(a.recordType == "ep" ? "EP" : a.kind.lowercased())", quiet: false)
                    if !a.libraryId.isEmpty {
                        Button { navigate(.album(a.libraryId)) } label: {
                            Text("Open the SYNK version").font(sans: 14, 600).foregroundStyle(Theme.fg.opacity(0.7))
                        }
                        .buttonStyle(.plain)
                    }
                    Text(have > 0 ? "\(have) of \(p.tracks.count) songs are on SYNK already." : "Not on SYNK yet. It shows up here once it has been added.")
                        .font(sans: 13).foregroundStyle(Theme.fg.opacity(0.45)).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16).padding(.bottom, 16)
                Rectangle().fill(Theme.hairline).frame(height: 0.5)
                LazyVStack(spacing: 0) {
                    ForEach(Array(p.tracks.enumerated()), id: \.offset) { _, t in
                        CatalogTrackRow(track: t, numbered: true, covered: covered)
                    }
                }
                let date = Catalog.longDate(a.releaseDate)
                if date != nil || !a.label.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        if let date { Text(date) }
                        if !a.label.isEmpty { Text(a.label) }
                    }
                    .font(sans: 13).foregroundStyle(Theme.fg.opacity(0.45))
                    .padding(.horizontal, 16).padding(.top, 16)
                }
            }
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
        .background(Theme.ink)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func artistAction(_ a: CatalogAlbum) -> (() -> Void)? {
        if a.artistId.isEmpty { return nil }
        return { navigate(.catalogArtist(a.artistId)) }
    }
}

// MARK: your requests

extension MusicRequest {
    /// Songs have no catalogue page of their own.
    var route: Route? {
        switch kind {
        case "artist": return .catalogArtist(catalogId)
        case "album": return .catalogAlbum(catalogId)
        default: return nil
        }
    }
}

/// What you asked for and whether it has been added yet.
struct RequestsView: View {
    @State private var list: [MusicRequest]?
    @Environment(\.navigate) private var navigate

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Music you asked for that is not on SYNK yet. It moves to Added once it is in the library.")
                    .font(sans: 14).foregroundStyle(Theme.fg.opacity(0.55))
                    .padding(.horizontal, 16).padding(.bottom, 12)
                if let list {
                    if list.isEmpty {
                        Text("Nothing requested yet. Search for anything, and if it is not on SYNK you can request it.")
                            .font(sans: 15).foregroundStyle(Theme.fg.opacity(0.55)).multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity).padding(.horizontal, 16).padding(.vertical, 64)
                    }
                    LazyVStack(spacing: 0) {
                        ForEach(Array(list.enumerated()), id: \.offset) { _, r in row(r) }
                    }
                } else {
                    Loading()
                }
            }
            .padding(.bottom, 24)
        }
        .background(Theme.ink)
        .navigationTitle("Your Requests")
        .navigationBarTitleDisplayMode(.large)
        .task { await load() }
        .refreshable { await load() }
    }

    private func row(_ r: MusicRequest) -> some View {
        let added = r.status == "added"
        return HStack(spacing: 12) {
            Artwork(url: Catalog.sized(r.cover, 120), radius: 8, round: r.kind == "artist").frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 1) {
                Text(r.title).font(sans: 16).foregroundStyle(Theme.fg).lineLimit(1)
                Text(r.subtitle).font(sans: 13).foregroundStyle(Theme.fg.opacity(0.55)).lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(r.statusLabel).font(sans: 14, added ? 600 : 400).foregroundStyle(added ? Theme.fg : Theme.fg.opacity(0.55))
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
        .onTapGesture { if let route = r.route { navigate(route) } }
        .hairline(76)
    }

    private func load() async {
        if let l = try? await API.shared.musicRequests() { list = l } else if list == nil && !Task.isCancelled { list = [] }
    }
}
