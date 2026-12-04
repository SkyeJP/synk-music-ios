import SwiftUI

private func n(_ v: Int) -> String { WrappedFormat.n(v) }

/// A ranked row: rank, artwork, title and a lighter line under it.
struct WrappedRankRow: View {
    let rank: Int
    let cover: String
    let title: String
    let subtitle: String
    var round = false
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        HStack(spacing: 14) {
            Text(verbatim: String(rank))
                .font(display: 24, 800)
                .foregroundStyle(ink)
                .frame(width: 28, alignment: .leading)
            WrappedArt(url: cover, radius: 6, round: round)
                .frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(sans: 17, 700).foregroundStyle(Color.white).lineLimit(1)
                if !subtitle.isEmpty {
                    Text(verbatim: subtitle).font(sans: 14, 500).foregroundStyle(Color.white.opacity(0.7)).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

// MARK: 13 to 15 countdown

/// A top-three song on its own full-bleed cover, text along the bottom.
struct WrappedCountdownSlide: View {
    let song: WrappedSong
    let step: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 0)
            if song.rank == 1 {
                Text("Your top song").font(sans: 20, 700).foregroundStyle(Color.white.opacity(0.85)).wrappedIn(0)
            } else {
                Text(verbatim: "#\(song.rank)")
                    .font(display: 120, 800)
                    .tracking(-5)
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .wrappedIn(0, y: 30)
            }
            Text(verbatim: song.name)
                .font(display: 44, 800)
                .tracking(-1.6)
                .foregroundStyle(Color.white)
                .lineLimit(3)
                .minimumScaleFactor(0.5)
                .padding(.top, 4)
                .wrappedIn(0.12, y: 24)
            Text(verbatim: song.artist)
                .font(sans: 22, 600)
                .foregroundStyle(Color.white.opacity(0.85))
                .lineLimit(2)
                .padding(.top, 6)
                .wrappedIn(0.22, y: 20)
            if let line {
                Text(verbatim: line)
                    .font(sans: 18, 600)
                    .foregroundStyle(Color.white.opacity(0.8))
                    .padding(.top, 16)
                    .wrappedThen(step)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .padding(.bottom, 6)
    }

    private var line: String? {
        switch song.rank {
        case 1:
            if let m = song.firstMonth { return "You first played this in \(m) and went on to play it \(n(song.plays)) times." }
            return "You played it \(n(song.plays)) times."
        case 2:
            if song.firstWeekPlays >= 5 { return "You played it \(n(song.firstWeekPlays)) times in its first week." }
            if let m = song.firstMonth { return "\(n(song.plays)) plays since \(m)." }
            return "\(n(song.plays)) plays."
        default:
            return nil
        }
    }
}

// MARK: 16 top songs

struct WrappedTopSongsSlide: View {
    let songs: [WrappedSong]

    var body: some View {
        WrappedColumn(spacing: 0) {
            Text("Your top songs").wrappedHeadline(40, lines: 2).wrappedIn(0)
            VStack(spacing: 14) {
                ForEach(Array(songs.prefix(5).enumerated()), id: \.offset) { i, s in
                    WrappedRankRow(rank: s.rank, cover: s.cover, title: s.name, subtitle: s.artist)
                        .wrappedIn(0.15 + Double(i) * 0.1, x: 30, y: 0)
                }
            }
            .padding(.top, 26)
        }
    }
}

// MARK: 17 playlist

struct WrappedPlaylistSlide: View {
    @ObservedObject var model: WrappedStoryModel
    let step: Int
    let size: CGSize

    var body: some View {
        let side = min(size.width * 0.74, size.height * 0.44)
        WrappedColumn(spacing: 0) {
            WrappedPlaylistCover(year: model.data.year)
                .frame(width: side, height: side)
                .wrappedShadow()
                .wrappedIn(0, y: 40, scale: 0.85)
                .allowsHitTesting(false)
            VStack(spacing: 18) {
                Text("Ta-da! All your favourite songs in one playlist")
                    .wrappedHeadline(30)
                    .allowsHitTesting(false)
                WrappedSaveButton(state: model.save, idle: "Add to your library", done: "Saved to your library") {
                    model.savePlaylist()
                }
            }
            .padding(.top, 26)
            .wrappedThen(step)
        }
    }
}

/// A white pill that saves something, then says it is done; errors show under it.
struct WrappedSaveButton: View {
    let state: WrappedSave
    let idle: String
    let done: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Button(action: action) {
                HStack(spacing: 10) {
                    if state == .saving { ProgressView().tint(Color.black) }
                    if state == .saved { SynkIcon(SynkIcons.check, size: 18, tint: Color.black, stroke: 2.4) }
                    Text(verbatim: state == .saved ? done : idle)
                }
                .font(sans: 16, 700)
                .foregroundStyle(Color.black)
                .padding(.horizontal, 26)
                .frame(height: 50)
                .background(Capsule().fill(Color.white))
                .contentShape(Capsule())
            }
            .buttonStyle(PressStyle())
            .disabled(state == .saving || state == .saved)
            if case .failed(let m) = state {
                Text(verbatim: m)
                    .font(sans: 13, 500)
                    .foregroundStyle(Color.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .allowsHitTesting(false)
            }
        }
    }
}

// MARK: 19 top playlists

struct WrappedTopPlaylistsSlide: View {
    @ObservedObject var model: WrappedStoryModel
    let step: Int
    let size: CGSize

    var body: some View {
        let lists = Array(model.data.topPlaylists.prefix(5))
        let side = min(size.width * 0.27, size.height * 0.15)
        WrappedColumn(spacing: 0) {
            VStack(spacing: 8) {
                Text("Your top playlists").wrappedHeadline(40, lines: 2).wrappedIn(0)
                Text("Tap to explore").wrappedCopy(16, weight: 600).wrappedThen(step)
            }
            .allowsHitTesting(false)
            WrappedCollage(covers: lists.map { $0.cover }, side: side)
                .padding(.vertical, 18)
                .allowsHitTesting(false)
            VStack(spacing: 2) {
                ForEach(Array(lists.enumerated()), id: \.offset) { i, p in
                    WrappedPlaylistName(rank: p.rank, name: p.name, enabled: p.id != nil) {
                        if let id = p.id { model.openPlaylist(id) }
                    }
                    .wrappedIn(0.3 + Double(i) * 0.08, x: 24, y: 0)
                }
            }
        }
    }
}

private struct WrappedPlaylistName: View {
    let rank: Int
    let name: String
    let enabled: Bool
    let action: () -> Void
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(verbatim: String(rank)).font(display: 22, 800).foregroundStyle(ink).frame(width: 24, alignment: .leading)
                Text(verbatim: name).font(display: 22, 800).tracking(-0.6).foregroundStyle(Color.white).lineLimit(1)
                Spacer(minLength: 6)
                if enabled { SynkIcon(SynkIcons.chevronRight, size: 16, tint: Color.white.opacity(0.6)) }
            }
            .padding(.vertical, 7)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .disabled(!enabled)
    }
}

/// Up to four covers in a tilted two by two grid.
struct WrappedCollage: View {
    let covers: [String]
    let side: CGFloat

    var body: some View {
        let list = Array(covers.prefix(4))
        let cols = [GridItem(.fixed(side), spacing: 8), GridItem(.fixed(side), spacing: 8)]
        LazyVGrid(columns: cols, spacing: 8) {
            ForEach(Array(list.enumerated()), id: \.offset) { i, c in
                WrappedArt(url: c, radius: 6)
                    .frame(width: side, height: side)
                    .wrappedIn(0.1 + Double(i) * 0.1, y: 0, scale: 0.6)
            }
        }
        .frame(width: side * 2 + 8)
        .rotationEffect(.degrees(-4))
        .wrappedShadow()
    }
}

// MARK: 20 to 22 albums

struct WrappedAlbumsIntroSlide: View {
    let data: WrappedData
    let step: Int
    let size: CGSize

    var body: some View {
        let side = min(size.width * 0.42, size.height * 0.24)
        WrappedColumn(spacing: 0) {
            WrappedSleeveStack(covers: data.topAlbums.prefix(4).map { $0.cover }, side: side)
            Text(verbatim: "You played \(WrappedFormat.count(data.albumCount, "album", "albums"))")
                .wrappedHeadline(40)
                .padding(.top, 24)
                .wrappedIn(0.3, y: 20)
            VStack(spacing: 14) {
                Text("Dig through your crate to find your number one.").wrappedCopy(20)
                Text("Swipe to browse").wrappedCopy(15, weight: 700).opacity(0.8)
            }
            .padding(.top, 14)
            .wrappedThen(step)
        }
    }
}

/// Albums from the lowest rank up, flicked through one at a time like a crate.
struct WrappedAlbumCrateSlide: View {
    @ObservedObject var model: WrappedStoryModel
    let size: CGSize
    @State private var drag: CGFloat = 0

    var body: some View {
        let albums = model.crate
        let i = min(max(0, model.crateIndex), max(0, albums.count - 1))
        let side = min(size.width * 0.76, size.height * 0.44)
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ZStack {
                ForEach(Array(albums.enumerated()), id: \.offset) { k, a in
                    if k >= i - 1 && k <= i + 2 {
                        WrappedCrateSleeve(cover: a.cover, depth: k - i, side: side, width: size.width, drag: k == i ? drag : 0)
                            .zIndex(Double(10 - abs(k - i)))
                    }
                }
            }
            .frame(width: size.width, height: side * 1.18)
            .contentShape(Rectangle())
            .gesture(swipe(i, albums.count))
            if albums.indices.contains(i) {
                WrappedCrateCaption(album: albums[i], top: i == albums.count - 1)
                    .id(i)
                    .transition(AnyTransition.opacity)
                    .padding(.top, 18)
                    .allowsHitTesting(false)
            }
            Spacer(minLength: 0)
            WrappedCrateControls(index: i, count: albums.count,
                                 back: { move(to: i - 1, count: albums.count) },
                                 forward: { move(to: i + 1, count: albums.count) },
                                 done: { model.next() })
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.84), value: model.crateIndex)
    }

    private func move(to k: Int, count: Int) {
        guard k >= 0, k < count else { return }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.84)) { model.crateIndex = k }
    }

    private func swipe(_ i: Int, _ count: Int) -> some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { v in drag = v.translation.width }
            .onEnded { v in
                let dx = v.translation.width
                withAnimation(.spring(response: 0.45, dampingFraction: 0.84)) {
                    if dx < -60, i < count - 1 {
                        model.crateIndex = i + 1
                    } else if dx > 60, i > 0 {
                        model.crateIndex = i - 1
                    }
                    drag = 0
                }
            }
    }
}

private struct WrappedCrateSleeve: View {
    let cover: String
    let depth: Int
    let side: CGFloat
    let width: CGFloat
    let drag: CGFloat

    var body: some View {
        let gone = depth < 0
        let d = CGFloat(max(0, depth))
        WrappedArt(url: cover, radius: 6)
            .frame(width: side, height: side)
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Color.white.opacity(0.15), lineWidth: 1))
            .brightness(-0.12 * Double(d))
            .wrappedShadow()
            .scaleEffect(1 - d * 0.08)
            .rotation3DEffect(.degrees(Double(d) * 16), axis: (x: 1, y: 0, z: 0), anchor: .bottom, perspective: 0.6)
            .offset(x: gone ? -width * 1.1 : drag, y: -d * side * 0.1)
            .rotationEffect(.degrees(gone ? -18 : Double(drag / 22)))
            .opacity(gone ? 0 : 1 - Double(d) * 0.22)
    }
}

private struct WrappedCrateCaption: View {
    let album: WrappedAlbum
    let top: Bool

    var body: some View {
        VStack(spacing: 6) {
            Text(verbatim: top ? "Your top album" : "Your #\(album.rank) album").wrappedCopy(18, weight: 700)
            Text(verbatim: album.name).wrappedHeadline(32, lines: 2)
            if !album.artist.isEmpty { Text(verbatim: album.artist).wrappedCopy(18) }
            Text(verbatim: top ? "You listened to it for \(n(album.minutes)) minutes."
                               : "You played this album on \(n(album.days)) different days.")
                .wrappedCopy(16, weight: 600)
                .padding(.top, 4)
        }
    }
}

private struct WrappedCrateControls: View {
    let index: Int
    let count: Int
    let back: () -> Void
    let forward: () -> Void
    let done: () -> Void

    var body: some View {
        HStack {
            arrow(flip: true, action: back).opacity(index > 0 ? 1 : 0.3).disabled(index == 0)
            Spacer(minLength: 0)
            if index >= count - 1 {
                Button(action: done) {
                    Text("Continue")
                        .font(sans: 16, 700)
                        .foregroundStyle(Color.black)
                        .padding(.horizontal, 30)
                        .frame(height: 50)
                        .background(Capsule().fill(Color.white))
                }
                .buttonStyle(PressStyle())
                .transition(AnyTransition.opacity.combined(with: AnyTransition.scale(scale: 0.9)))
            }
            Spacer(minLength: 0)
            arrow(flip: false, action: forward).opacity(index < count - 1 ? 1 : 0)
                .disabled(index >= count - 1)
        }
        .padding(.bottom, 4)
    }

    private func arrow(flip: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            SynkIcon(SynkIcons.chevronRight, size: 20, tint: Color.white, stroke: 2.2)
                .rotationEffect(.degrees(flip ? 180 : 0))
                .frame(width: 52, height: 52)
                .background(Circle().fill(Color.white.opacity(0.14)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.3), lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(flip ? "Previous album" : "Next album")
    }
}

struct WrappedTopAlbumsSlide: View {
    let albums: [WrappedAlbum]
    let step: Int
    let size: CGSize

    var body: some View {
        let list = Array(albums.prefix(5))
        let side = min(size.width * 0.34, size.height * 0.2)
        WrappedColumn(spacing: 0) {
            Text("Your top albums").wrappedHeadline(40, lines: 2).wrappedIn(0)
            WrappedFan(covers: list.map { $0.cover }, side: side, round: false)
                .padding(.vertical, 20)
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(list.enumerated()), id: \.offset) { _, a in
                    WrappedNumberedLine(rank: a.rank, title: a.name, subtitle: a.artist)
                }
            }
            .wrappedThen(step)
        }
    }
}

/// Covers fanned like a hand of cards, the first on top in the middle.
struct WrappedFan: View {
    let covers: [String]
    let side: CGFloat
    let round: Bool

    var body: some View {
        let list = Array(covers.prefix(5))
        let mid = Double(list.count - 1) / 2
        ZStack {
            ForEach(Array(list.enumerated().reversed()), id: \.offset) { i, c in
                let slot = WrappedFan.slot(i, count: list.count)
                let k = Double(slot) - mid
                WrappedArt(url: c, radius: 6, round: round)
                    .frame(width: i == 0 ? side * 1.2 : side, height: i == 0 ? side * 1.2 : side)
                    .overlay {
                        if round {
                            Circle().strokeBorder(Color.white.opacity(0.4), lineWidth: 2)
                        }
                    }
                    .wrappedShadow()
                    .rotationEffect(.degrees(k * 9))
                    .offset(x: CGFloat(k) * side * 0.42, y: CGFloat(abs(k)) * side * 0.1)
                    .zIndex(Double(10 - i))
                    .wrappedIn(0.1 + Double(i) * 0.08, y: 40, scale: 0.8)
            }
        }
        .frame(height: side * 1.4)
    }

    /// The order across the fan: #1 in the middle, then alternating out to the sides.
    static func slot(_ i: Int, count: Int) -> Int {
        let order: [Int]
        switch count {
        case 5: order = [2, 1, 3, 0, 4]
        case 4: order = [1, 2, 0, 3]
        case 3: order = [1, 0, 2]
        case 2: order = [0, 1]
        default: order = [0]
        }
        return order.indices.contains(i) ? order[i] : i
    }
}

/// "1  Name" with a lighter second line, for the numbered lists under collages.
struct WrappedNumberedLine: View {
    let rank: Int
    let title: String
    let subtitle: String
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(verbatim: String(rank)).font(display: 20, 800).foregroundStyle(ink).frame(width: 22, alignment: .leading)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: title).font(sans: 17, 700).foregroundStyle(Color.white).lineLimit(1)
                if !subtitle.isEmpty {
                    Text(verbatim: subtitle).font(sans: 14, 500).foregroundStyle(Color.white.opacity(0.7)).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
    }
}
