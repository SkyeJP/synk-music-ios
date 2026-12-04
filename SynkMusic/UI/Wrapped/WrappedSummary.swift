import SwiftUI

private func n(_ v: Int) -> String { WrappedFormat.n(v) }

/// The three summary cards side by side, swiped through, each shareable as a picture.
struct WrappedSummarySlide: View {
    @ObservedObject var model: WrappedStoryModel
    let size: CGSize
    @State private var shown: Int? = 0
    @State private var busy = false

    static let ratio: CGFloat = 0.62

    var body: some View {
        let w = min(size.width * 0.9, max(160, (size.height - 170) * WrappedSummarySlide.ratio))
        let h = w / WrappedSummarySlide.ratio
        let page = shown ?? 0
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(0..<3, id: \.self) { i in
                        WrappedSummaryCard(model: model, kind: i, width: w)
                            .frame(width: w, height: h)
                            .id(i)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $shown)
            .safeAreaPadding(.horizontal, max(0, (size.width - w) / 2))
            .frame(width: size.width, height: h)
            .wrappedIn(0, y: 40)
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(Color.white.opacity(i == page ? 1 : 0.35))
                        .frame(width: 7, height: 7)
                }
            }
            .padding(.top, 14)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            Text("Swipe for more")
                .font(sans: 14, 600)
                .foregroundStyle(Color.white.opacity(0.75))
                .padding(.top, 8)
                .allowsHitTesting(false)
            if model.data.sources.lastfmPlays > 0 {
                Text("Includes your Last.fm scrobbles from before you joined SYNK.")
                    .font(sans: 12, 500)
                    .foregroundStyle(Color.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
                    .allowsHitTesting(false)
            }
            Spacer(minLength: 0)
            WrappedSharePill(title: "Share", busy: busy) { share(page) }
                .padding(.top, 10)
        }
        .onChange(of: shown) { _, v in model.page = v ?? 0 }
    }

    private func share(_ page: Int) {
        guard !busy else { return }
        busy = true
        model.sharing = true
        let m = model
        Task {
            await WrappedArt.preload(WrappedShare.pictures(m, .summary))
            let w = WrappedShare.canvas.width - 48
            let picture = ZStack {
                WrappedTheme.ground
                WrappedBackground(kind: .ripple(WrappedSummaryCard.theme(page)))
                WrappedSummaryCard(model: m, kind: page, width: w)
                    .frame(width: w, height: w / WrappedSummarySlide.ratio)
            }
            guard let image = WrappedShare.render(picture) else {
                busy = false
                m.sharing = false
                return
            }
            WrappedShare.present(image) {
                busy = false
                m.sharing = false
            }
        }
    }
}

/// One summary card: "Your Year in Music", "Your Musical Self" or "Your Top Song".
struct WrappedSummaryCard: View {
    @ObservedObject var model: WrappedStoryModel
    let kind: Int
    let width: CGFloat

    static func theme(_ kind: Int) -> WrappedTheme { [WrappedTheme.ripple, .violet, .mint][max(0, min(2, kind))] }

    var body: some View {
        let theme = WrappedSummaryCard.theme(kind)
        let shape = RoundedRectangle(cornerRadius: width * 0.06, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            switch kind {
            case 0: WrappedYearCard(data: model.data, width: width)
            case 1: WrappedSelfCard(data: model.data, avatar: model.avatar, width: width)
            default: WrappedTopSongCard(song: model.data.topSongs.first, width: width)
            }
            Spacer(minLength: 0)
            WrappedSignature(size: width * 0.07)
        }
        .padding(width * 0.07)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(
            ZStack {
                Color(hex: 0x181818)
                LinearGradient(colors: [theme.shapes[0].opacity(0.55), theme.shapes[1].opacity(0.25), Color.clear],
                               startPoint: .topLeading, endPoint: .center)
            }
        )
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
        .environment(\.wrappedInk, theme.headline)
        .shadow(color: Color.black.opacity(0.45), radius: 22, y: 12)
    }
}

/// A picture in a white frame, like a print pinned to the card.
private struct WrappedFramed: View {
    let url: String
    let side: CGFloat
    var round = false

    var body: some View {
        WrappedArt(url: url, radius: round ? 0 : 4, round: round)
            .frame(width: side, height: side)
            .padding(side * 0.05)
            .background((round ? AnyShape(Circle()) : AnyShape(RoundedRectangle(cornerRadius: 6, style: .continuous))).fill(Color.white))
            .rotationEffect(.degrees(-2))
            .shadow(color: Color.black.opacity(0.4), radius: 12, y: 6)
    }
}

private struct WrappedCardTitle: View {
    let text: String
    let width: CGFloat
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        Text(verbatim: text)
            .font(display: width * 0.085, 800)
            .tracking(-width * 0.003)
            .foregroundStyle(ink)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}

private struct WrappedCardLabel: View {
    let text: String
    let width: CGFloat

    var body: some View {
        Text(verbatim: text)
            .font(sans: width * 0.042, 700)
            .foregroundStyle(Color.white.opacity(0.7))
            .lineLimit(1)
    }
}

private struct WrappedCardValue: View {
    let text: String
    let width: CGFloat
    var scale: CGFloat = 0.075

    var body: some View {
        Text(verbatim: text)
            .font(display: width * scale, 800)
            .tracking(-width * 0.002)
            .foregroundStyle(Color.white)
            .lineLimit(2)
            .minimumScaleFactor(0.5)
    }
}

private struct WrappedYearCard: View {
    let data: WrappedData
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WrappedCardTitle(text: "Your Year in Music", width: width)
            HStack {
                Spacer(minLength: 0)
                WrappedFramed(url: data.topArtists.first?.image ?? "", side: width * 0.36)
                Spacer(minLength: 0)
            }
            .padding(.top, width * 0.04)
            HStack(alignment: .top, spacing: width * 0.05) {
                if !data.topArtists.isEmpty {
                    WrappedCardList(title: "Top artists", names: data.topArtists.prefix(5).map { $0.name }, width: width)
                }
                if !data.topSongs.isEmpty {
                    WrappedCardList(title: "Top songs", names: data.topSongs.prefix(5).map { $0.name }, width: width)
                }
            }
            .padding(.top, width * 0.05)
            HStack(alignment: .top, spacing: width * 0.05) {
                VStack(alignment: .leading, spacing: 2) {
                    WrappedCardLabel(text: "Minutes listened", width: width)
                    WrappedCardValue(text: n(data.minutes), width: width)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let g = data.topGenre {
                    VStack(alignment: .leading, spacing: 2) {
                        WrappedCardLabel(text: "Top genre", width: width)
                        WrappedCardValue(text: g, width: width)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.top, width * 0.04)
        }
    }
}

private struct WrappedCardList: View {
    let title: String
    let names: [String]
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: width * 0.012) {
            WrappedCardLabel(text: title, width: width).padding(.bottom, 2)
            ForEach(Array(names.enumerated()), id: \.offset) { i, name in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: String(i + 1))
                        .font(sans: width * 0.042, 800)
                        .foregroundStyle(Color.white.opacity(0.55))
                        .frame(width: width * 0.04, alignment: .leading)
                    Text(verbatim: name)
                        .font(sans: width * 0.046, 700)
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct WrappedSelfCard: View {
    let data: WrappedData
    let avatar: String?
    let width: CGFloat

    var body: some View {
        let picture = (avatar ?? "").isEmpty ? (data.topArtists.first?.image ?? "") : (avatar ?? "")
        VStack(alignment: .leading, spacing: 0) {
            WrappedCardTitle(text: "Your Musical Self", width: width)
            HStack {
                Spacer(minLength: 0)
                WrappedFramed(url: picture, side: width * 0.42, round: true)
                Spacer(minLength: 0)
            }
            .padding(.top, width * 0.05)
            VStack(alignment: .leading, spacing: width * 0.04) {
                if let a = data.listeningAge?.age { stat("Listening age", String(a)) }
                if let s = data.soundStatus?.title { stat("Sound status", s) }
                if let p = data.listeningPlace?.title { stat("Listening place", p) }
            }
            .padding(.top, width * 0.06)
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            WrappedCardLabel(text: label, width: width)
            WrappedCardValue(text: value, width: width, scale: 0.08)
        }
    }
}

private struct WrappedTopSongCard: View {
    let song: WrappedSong?
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WrappedCardTitle(text: "Your Top Song", width: width)
            if let song {
                HStack {
                    Spacer(minLength: 0)
                    WrappedFramed(url: song.cover, side: width * 0.62)
                    Spacer(minLength: 0)
                }
                .padding(.top, width * 0.06)
                WrappedCardValue(text: song.name, width: width, scale: 0.1)
                    .padding(.top, width * 0.06)
                if !song.artist.isEmpty {
                    Text(verbatim: song.artist)
                        .font(sans: width * 0.055, 600)
                        .foregroundStyle(Color.white.opacity(0.8))
                        .lineLimit(1)
                        .padding(.top, 2)
                }
                Text(verbatim: "\(n(song.plays)) plays")
                    .font(sans: width * 0.05, 700)
                    .foregroundStyle(WrappedTheme.mint.headline)
                    .padding(.top, width * 0.03)
            }
        }
    }
}
