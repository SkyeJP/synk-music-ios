import SwiftUI
import UIKit

/// "Share this story": the slide as shown, drawn still at 360 x 640 points and
/// rendered at 3x for a 1080 x 1920 picture, with the SYNK logo at the bottom.
@MainActor
enum WrappedShare {
    static let canvas = CGSize(width: 360, height: 640)

    static func render<V: View>(_ view: V) -> UIImage? {
        let r = ImageRenderer(content: view
            .frame(width: canvas.width, height: canvas.height)
            .environment(\.wrappedStill, true)
            .environment(\.colorScheme, .dark))
        r.proposedSize = ProposedViewSize(canvas)
        r.scale = 3
        r.isOpaque = true
        return r.uiImage
    }

    /// The share sheet over whatever is on top; `done` runs when it closes.
    static func present(_ image: UIImage, done: @escaping () -> Void) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
        guard var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            done()
            return
        }
        while let p = top.presentedViewController { top = p }
        let sheet = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, _, _, _ in done() }
        top.present(sheet, animated: true)
    }

    /// Pictures a slide shows, loaded before drawing so they are in the picture.
    static func pictures(_ m: WrappedStoryModel, _ s: WrappedSlide) -> [String] {
        let d = m.data
        switch s {
        case .firstSong: return [d.firstSong?.song.cover ?? ""] + d.topSongs.prefix(2).map { $0.cover }
        case .song(let i):
            let c = d.topSongs[wrappedSafe: i]?.cover ?? ""
            return [c, Covers.large(c)]
        case .topSongs: return d.topSongs.prefix(5).map { $0.cover }
        case .topPlaylists: return d.topPlaylists.prefix(4).map { $0.cover }
        case .topAlbums: return d.topAlbums.prefix(5).map { $0.cover }
        case .place: return (d.listeningPlace?.songs ?? []).map { $0.cover }
        case .topArtist: return [d.topArtists.first?.image ?? ""]
        case .topArtists: return d.topArtists.prefix(5).map { $0.image }
        case .year(let i): return [d.pastYears[wrappedSafe: i]?.picture ?? ""]
        case .summary: return [d.topArtists.first?.image ?? "", d.topSongs.first?.cover ?? "", m.avatar ?? ""]
        default: return []
        }
    }
}

/// A slide laid out for a shared picture: its background, the slide, the logo.
struct WrappedSharePage: View {
    @ObservedObject var model: WrappedStoryModel
    let slide: WrappedSlide

    var body: some View {
        let content = CGSize(width: WrappedShare.canvas.width - 48, height: WrappedShare.canvas.height - 130)
        ZStack {
            WrappedTheme.ground
            WrappedBackground(kind: model.backdrop(for: slide))
            VStack(spacing: 0) {
                WrappedSlideView(model: model, slide: slide, size: content)
                    .frame(width: content.width, height: content.height)
                    .padding(.top, 44)
                Spacer(minLength: 0)
                WrappedSignature(size: 24)
                    .padding(.bottom, 30)
            }
            .foregroundStyle(Color.white)
        }
        .environment(\.wrappedInk, model.ink(for: slide))
    }
}

extension WrappedStoryModel {
    /// Draws the slide showing now and opens the share sheet; the story holds still meanwhile.
    func shareSlide() {
        guard !sharing else { return }
        sharing = true
        let s = slide
        Task {
            await WrappedArt.preload(WrappedShare.pictures(self, s))
            guard let image = WrappedShare.render(WrappedSharePage(model: self, slide: s)) else {
                sharing = false
                return
            }
            WrappedShare.present(image) { [weak self] in self?.sharing = false }
        }
    }
}

/// The white "Share this story" pill.
struct WrappedSharePill: View {
    var title = "Share this story"
    let busy: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if busy {
                    ProgressView().tint(Color.black)
                } else {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 15, weight: .bold))
                }
                Text(verbatim: title).font(sans: 16, 700)
            }
            .foregroundStyle(Color.black)
            .padding(.horizontal, 22)
            .frame(height: 48)
            .background(Capsule().fill(Color.white))
            .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .disabled(busy)
    }
}
