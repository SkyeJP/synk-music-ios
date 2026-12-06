import SwiftUI

/// Requests sent from this device, and the message that says how each went.
@MainActor
final class RequestStore: ObservableObject {
    static let shared = RequestStore()
    @Published private(set) var sent: Set<String> = []
    @Published var message: String?
    private var hide: Task<Void, Never>?

    static func key(_ kind: String, _ id: String) -> String { "\(kind):\(id)" }

    func isRequested(_ kind: String, _ id: String) -> Bool { sent.contains(RequestStore.key(kind, id)) }

    @discardableResult
    func send(_ kind: String, _ id: String) async -> Bool {
        do {
            let r = try await API.shared.requestMusic(kind: kind, id: id)
            sent.insert(RequestStore.key(kind, id))
            let what = kind == "album" ? Catalog.kindLabel(r.request.recordType) : Catalog.kindLabel(kind)
            show(r.created ? "\(what) requested" : "Already requested, your name is on it")
            return true
        } catch {
            show((error as? APIError)?.message ?? "Could not send the request")
            return false
        }
    }

    private func show(_ text: String) {
        withAnimation(.easeOut(duration: 0.2)) { message = text }
        hide?.cancel()
        hide = Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if Task.isCancelled { return }
            withAnimation(.easeOut(duration: 0.2)) { message = nil }
        }
    }
}

/// Request, then Requested once it has been asked for (components/catalog/RequestButton.tsx).
struct RequestButton: View {
    enum Size { case small, medium, large }

    let kind: String
    let id: String
    var requested = false
    var size = Size.small
    var label = "Request"
    /// Outlined rather than filled white.
    var quiet = true
    @ObservedObject private var requests = RequestStore.shared
    @State private var busy = false

    var body: some View {
        let done = requested || requests.isRequested(kind, id)
        let ink = done ? Theme.muted : (quiet ? Theme.fg : Color.black)
        let m = metrics
        Button {
            guard !done, !busy else { return }
            busy = true
            Task {
                await requests.send(kind, id)
                busy = false
            }
        } label: {
            HStack(spacing: size == .small ? 6 : 8) {
                SynkIcon(done ? SynkIcons.check : SynkIcons.plus, size: m.icon, tint: ink, stroke: 2.2)
                Text(done ? "Requested" : label).font(sans: m.font, 700).foregroundStyle(ink).lineLimit(1)
            }
            .padding(.horizontal, m.pad)
            .frame(height: m.height)
            .frame(maxWidth: size == .large ? .infinity : nil)
            .background(Capsule().fill(done || quiet ? Color.clear : Theme.fg))
            .overlay(Capsule().strokeBorder(Color.white.opacity(done ? 0.15 : 0.3), lineWidth: done || quiet ? 1 : 0))
            .contentShape(Capsule())
            .opacity(busy ? 0.6 : 1)
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: size != .large, vertical: false)
    }

    private var metrics: (font: CGFloat, icon: CGFloat, pad: CGFloat, height: CGFloat) {
        switch size {
        case .small: return (13, 14, 12, 32)
        case .medium: return (14, 17, 16, 40)
        case .large: return (15, 17, 22, 52)
        }
    }
}

/// How the last request went, over the bottom of the page for a few seconds.
struct RequestToast: View {
    @ObservedObject private var requests = RequestStore.shared

    var body: some View {
        if let m = requests.message {
            Text(m).font(sans: 14, 600).foregroundStyle(Theme.fg).multilineTextAlignment(.center).lineLimit(2)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .glass(Color(hex: 0x1E1E20), Capsule(), opacity: 0.6)
                .padding(.horizontal, 24).padding(.bottom, 16)
                .onTapGesture { withAnimation(.easeOut(duration: 0.2)) { requests.message = nil } }
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}
