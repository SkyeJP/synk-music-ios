import SwiftUI
import UIKit

/// This year's Wrapped for Home. Nothing shows until the server has one that is out
/// (or an admin preview), so a failed or missing endpoint just leaves Home as it was.
@MainActor
final class WrappedModel: ObservableObject {
    @Published private(set) var response: WrappedResponse?

    var current: WrappedResponse? { response.flatMap { $0.isOpen ? $0 : nil } }

    func load() async {
        do {
            response = try await API.shared.wrapped()
        } catch {
            if Task.isCancelled || (error as? URLError)?.code == .cancelled || error is CancellationError { return }
            DebugLog.shared.add("wrapped: \(error.localizedDescription)", issue: false)
        }
    }
}

/// The full-width card at the top of Home that opens the story.
struct WrappedEntryCard: View {
    let year: Int
    let cover: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Artwork(url: cover, radius: 10)
                    .frame(width: 76, height: 76)
                    .shadow(color: Color.black.opacity(0.35), radius: 10, y: 6)
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: "SYNK Wrapped \(year)")
                        .font(display: 22, 800)
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("Your year in music is ready")
                        .font(sans: 14, 500)
                        .foregroundStyle(Color.white.opacity(0.8))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 4)
                SynkIcon(SynkIcons.chevronRight, size: 18, tint: Color.white.opacity(0.85))
            }
            .padding(12)
            .padding(.trailing, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(backdrop)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(PressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "SYNK Wrapped \(year). Your year in music is ready"))
        .accessibilityAddTraits(.isButton)
    }

    private var backdrop: some View {
        WrappedBackground(kind: .ripple(.ripple))
    }
}
