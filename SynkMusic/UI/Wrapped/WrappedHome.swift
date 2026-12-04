import SwiftUI
import UIKit

/// This year's Wrapped for Home. Nothing shows until the server has one that is out
/// (or an admin preview), so a failed or missing endpoint just leaves Home as it was.
@MainActor
final class WrappedModel: ObservableObject {
    @Published private(set) var response: WrappedResponse?
    @Published private(set) var seen: Set<WrappedChapter> = []
    @Published private(set) var opened = false
    @Published var playlistId: String?

    var current: WrappedResponse? { response.flatMap { $0.isOpen ? $0 : nil } }

    func load() async {
        do {
            let r = try await API.shared.wrapped()
            response = r
            if let id = r.playlistId { playlistId = id }
            refresh()
        } catch {
            if Task.isCancelled || (error as? URLError)?.code == .cancelled || error is CancellationError { return }
            DebugLog.shared.add("wrapped: \(error.localizedDescription)", issue: false)
        }
    }

    /// Re-reads what this device has seen of the story.
    func refresh() {
        guard let y = current?.year else { return }
        seen = WrappedProgress.seen(y)
        opened = WrappedProgress.furthest(y) != nil
    }

    /// The chapters this year's story has, in story order.
    func chapters(_ d: WrappedData, openedCount: Int?) -> [WrappedChapter] {
        var out: [WrappedChapter] = []
        for s in WrappedSlide.build(d, openedCount: openedCount) {
            if let c = s.chapter, !out.contains(c) { out.append(c) }
        }
        return out
    }
}

/// What Home opens full screen: the story (from a chapter or the start) or the party.
enum WrappedCover: Identifiable {
    case story(WrappedChapter?)
    case party

    var id: String {
        switch self {
        case .story(let c): return "story-\(c?.rawValue ?? "start")"
        case .party: return "party"
        }
    }
}

/// The top of Home while Wrapped is out: the Wrapped card, Wrapped Party,
/// the chapters to revisit and the saved Top Songs playlist.
struct WrappedHub: View {
    let year: Int
    let chapters: [WrappedChapter]
    let seen: Set<WrappedChapter>
    let opened: Bool
    let playlistId: String?
    let open: (WrappedCover) -> Void
    let openPlaylist: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 12) {
                WrappedHomeCard(year: year) { open(.story(nil)) }
                WrappedPartyCard(year: year) { open(.party) }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            if opened && !chapters.isEmpty {
                SectionHead("Revisit your Wrapped")
                Shelf {
                    ForEach(chapters, id: \.self) { c in
                        WrappedChapterTile(chapter: c, seen: seen.contains(c)) { open(.story(c)) }
                    }
                }
            }
            if let id = playlistId {
                WrappedPlaylistTile(year: year) { openPlaylist(id) }
                    .padding(.horizontal, 16)
                    .padding(.top, 18)
            }
        }
    }
}

/// "Your {year} Wrapped" over a rippling background.
private struct WrappedHomeCard: View {
    let year: Int
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Text(verbatim: "Your \(year) Wrapped")
                    .font(display: 34, 800)
                    .tracking(-1.2)
                    .foregroundStyle(WrappedTheme.ripple.headline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 8)
                Image("SynkLogo").resizable().scaledToFit().frame(width: 40, height: 40)
            }
            Text("Dive into your year in listening.")
                .font(sans: 16, 500)
                .foregroundStyle(Color.white.opacity(0.85))
                .padding(.top, 6)
            Spacer(minLength: 18)
            WrappedLetsGo(action: action)
        }
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 220, alignment: .topLeading)
        .background(WrappedBackground(kind: .ripple(.ripple)))
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
        .contentShape(shape)
        .onTapGesture(perform: action)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// "Play Wrapped Party".
private struct WrappedPartyCard: View {
    let year: Int
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Play Wrapped Party")
                    .font(display: 24, 800)
                    .tracking(-0.8)
                    .foregroundStyle(WrappedTheme.lime)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(verbatim: "Compare your \(year) listening with friends.")
                    .font(sans: 15, 500)
                    .foregroundStyle(Color.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            WrappedLetsGo(action: action)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WrappedBackground(kind: .ripple(.lime)).environment(\.wrappedStill, true))
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
        .contentShape(shape)
        .onTapGesture(perform: action)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

private struct WrappedLetsGo: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Let's go")
                .font(sans: 15, 700)
                .foregroundStyle(Color.black)
                .padding(.horizontal, 20)
                .frame(height: 42)
                .background(Capsule().fill(Color.white))
        }
        .buttonStyle(PressStyle())
    }
}

/// A chapter of the story to open again, marked once seen on this device.
private struct WrappedChapterTile: View {
    let chapter: WrappedChapter
    let seen: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Spacer(minLength: 0)
                Text(verbatim: chapter.title)
                    .font(display: 22, 800)
                    .tracking(-0.6)
                    .foregroundStyle(chapter.theme.headline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                if seen {
                    HStack(spacing: 5) {
                        SynkIcon(SynkIcons.check, size: 13, tint: Color.white, stroke: 2.4)
                        Text("Story viewed").font(sans: 13, 600).foregroundStyle(Color.white.opacity(0.85))
                    }
                }
            }
            .padding(14)
            .frame(width: 150, height: 190, alignment: .bottomLeading)
            .background(
                ZStack {
                    WrappedBackground(kind: .ripple(chapter.theme)).environment(\.wrappedStill, true)
                    LinearGradient(colors: [Color.clear, Color.black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
                }
            )
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(Text(verbatim: seen ? "\(chapter.title), story viewed" : chapter.title))
    }
}

/// The saved "Your Top Songs {year}" playlist.
private struct WrappedPlaylistTile: View {
    let year: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                WrappedPlaylistCover(year: year).frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "Your Top Songs \(year)").font(sans: 16, 700).foregroundStyle(Theme.fg).lineLimit(1)
                    Text("Playlist").font(sans: 14).foregroundStyle(Theme.fg.opacity(0.6))
                }
                Spacer(minLength: 6)
                SynkIcon(SynkIcons.chevronRight, size: 16, tint: Theme.fg.opacity(0.5))
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.surface2))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(PressStyle())
    }
}
