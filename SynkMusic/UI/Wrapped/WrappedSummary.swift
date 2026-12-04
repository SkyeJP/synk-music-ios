import SwiftUI
import UIKit

/// The last slide: the year on one card, saved as a picture or shared as a link.
/// It stays until the story is closed.
struct WrappedSummarySlide: View {
    let data: WrappedData
    let link: String?
    let pair: (Color, Color)

    var body: some View {
        VStack(spacing: 0) {
            WrappedSummaryCard(data: data)
                .allowsHitTesting(false)
                .wrappedReveal(0.05, y: 24)
            if data.sources.lastfmPlays > 0 {
                Text(verbatim: "Includes your Last.fm scrobbles from before you joined SYNK.")
                    .font(sans: 12, 500)
                    .foregroundStyle(Color.white.opacity(0.55))
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
                    .allowsHitTesting(false)
            }
            HStack(spacing: 10) {
                Button { saveImage() } label: {
                    Text("Save image")
                        .font(sans: 15, 700)
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(Capsule().fill(Color.white))
                }
                .buttonStyle(PressStyle())
                if let url = shareURL {
                    ShareLink(item: url) {
                        Text("Share link")
                            .font(sans: 15, 700)
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Capsule().fill(Color.white.opacity(0.16)))
                    }
                    .buttonStyle(PressStyle())
                }
            }
            .padding(.top, 16)
            .wrappedReveal(0.3)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var shareURL: URL? { link.flatMap { URL(string: $0) } }

    private func saveImage() {
        guard let image = WrappedShareImage.render(data, pair: pair) else { return }
        WrappedShareImage.present(image)
    }
}

/// The summary card on the slide's shapes, drawn at 360 x 640 points and
/// rendered at 3x for a 1080 x 1920 picture.
struct WrappedShareImage: View {
    let data: WrappedData
    let pair: (Color, Color)

    var body: some View {
        ZStack {
            WrappedPalette.night
            WrappedBackdrop(pair: pair, still: true)
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                WrappedSummaryCard(data: data)
                Spacer(minLength: 0)
                Text(verbatim: "synkmusic.co.uk")
                    .font(sans: 13, 600)
                    .foregroundStyle(Color.white.opacity(0.6))
                    .padding(.bottom, 26)
            }
            .padding(.horizontal, 24)
        }
        .frame(width: 360, height: 640)
    }

    @MainActor
    static func render(_ data: WrappedData, pair: (Color, Color)) -> UIImage? {
        let renderer = ImageRenderer(content: WrappedShareImage(data: data, pair: pair))
        renderer.proposedSize = ProposedViewSize(width: 360, height: 640)
        renderer.scale = 3
        renderer.isOpaque = true
        return renderer.uiImage
    }

    /// The share sheet over whatever is on top, with Save Image among its actions.
    @MainActor
    static func present(_ image: UIImage) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
        guard var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController else { return }
        while let p = top.presentedViewController { top = p }
        top.present(UIActivityViewController(activityItems: [image], applicationActivities: nil), animated: true)
    }
}

struct WrappedSummaryCard: View {
    let data: WrappedData

    var body: some View {
        let artists = data.topArtists.prefix(5).map { $0.name }
        let songs = data.topSongs.prefix(5).map { $0.name }
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: "SYNK Wrapped \(data.year)".uppercased())
                .font(sans: 12, 700)
                .tracking(3)
                .foregroundStyle(Color.white.opacity(0.7))
            Text(data.displayName)
                .font(display: 30, 800)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.top, 4)
            HStack(alignment: .top, spacing: 16) {
                stat(WrappedFormat.n(data.minutes), "Minutes")
                if let age = data.listeningAge?.age {
                    stat(String(age), "Listening age")
                } else {
                    stat(WrappedFormat.n(data.uniqueTracks), "Songs")
                }
            }
            .padding(.top, 18)
            if !artists.isEmpty || !songs.isEmpty {
                HStack(alignment: .top, spacing: 16) {
                    if !artists.isEmpty { ranked("Top artists", artists) }
                    if !songs.isEmpty { ranked("Top songs", songs) }
                }
                .padding(.top, 20)
            }
            if let g = data.topGenre {
                label("Top genre").padding(.top, 20)
                Text(g)
                    .font(display: 22, 800)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.top, 4)
            }
        }
        .foregroundStyle(Color.white)
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.black.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
    }

    private func label(_ text: String) -> some View {
        Text(text.uppercased())
            .font(sans: 11, 700)
            .tracking(1.4)
            .foregroundStyle(Color.white.opacity(0.6))
    }

    private func stat(_ value: String, _ name: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(display: 38, 800)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            label(name)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func ranked(_ title: String, _ names: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            label(title).padding(.bottom, 2)
            ForEach(Array(names.enumerated()), id: \.offset) { i, name in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(String(i + 1))
                        .font(sans: 13, 700)
                        .foregroundStyle(Color.white.opacity(0.5))
                        .frame(width: 12, alignment: .leading)
                    Text(name).font(sans: 15, 600).lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
