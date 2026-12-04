import SwiftUI
import UIKit

/// The six Wrapped themes: three neon colours for the background shapes and one for headlines.
enum WrappedTheme: CaseIterable {
    case ripple, lime, coral, violet, mint, gold

    var shapes: [Color] {
        switch self {
        case .ripple: return [Color(hex: 0x3D5AFE), Color(hex: 0x2EE6A8), Color(hex: 0xFF5A5F)]
        case .lime: return [Color(hex: 0xC6FF3D), Color(hex: 0x2EE6A8), Color(hex: 0x3D5AFE)]
        case .coral: return [Color(hex: 0xFF6B6B), Color(hex: 0xFF9F43), Color(hex: 0x3D5AFE)]
        case .violet: return [Color(hex: 0x7C4DFF), Color(hex: 0x3D5AFE), Color(hex: 0xFF4FD8)]
        case .mint: return [Color(hex: 0x2EE6A8), Color(hex: 0x00B4D8), Color(hex: 0xC6FF3D)]
        case .gold: return [Color(hex: 0xFFCC33), Color(hex: 0xFF6B6B), Color(hex: 0x7C4DFF)]
        }
    }

    var headline: Color {
        switch self {
        case .ripple: return Color(hex: 0xA9A4FF)
        case .lime: return Color(hex: 0xC6FF3D)
        case .coral: return Color(hex: 0xFF8F8F)
        case .violet: return Color(hex: 0xC7B8FF)
        case .mint: return Color(hex: 0x7CF5CF)
        case .gold: return Color(hex: 0xFFE066)
        }
    }

    static let ground = Color(hex: 0x121212)
    static let neon = Color(hex: 0xC6FF3D)
}

private struct WrappedStillKey: EnvironmentKey { static let defaultValue = false }
private struct WrappedInkKey: EnvironmentKey { static let defaultValue = WrappedTheme.ripple.headline }

extension EnvironmentValues {
    /// True while a slide is drawn for a shared picture: no motion, everything shown.
    var wrappedStill: Bool { get { self[WrappedStillKey.self] } set { self[WrappedStillKey.self] = newValue } }
    /// The headline colour of the slide's theme.
    var wrappedInk: Color { get { self[WrappedInkKey.self] } set { self[WrappedInkKey.self] = newValue } }
}

// MARK: backgrounds

enum WrappedBackdropKind: Equatable {
    case ripple(WrappedTheme)
    case swirl(WrappedTheme)
    case cover(String)
    case scene(String)
}

/// Near-black ground with soft neon shapes, or a full-bleed cover.
struct WrappedBackground: View {
    let kind: WrappedBackdropKind

    var body: some View {
        ZStack {
            WrappedTheme.ground
            switch kind {
            case .ripple(let t): WrappedRipples(theme: t)
            case .swirl(let t): WrappedSwirl(theme: t)
            case .cover(let url): WrappedCoverBackground(url: url)
            case .scene(let kind): WrappedScene(kind: kind)
            }
        }
        .clipped()
    }
}

/// Drives a drawing with the time, or holds it still for a shared picture.
struct WrappedMotion<Content: View>: View {
    var fps: Double = 30
    @ViewBuilder let content: (Double) -> Content
    @Environment(\.wrappedStill) private var still

    var body: some View {
        if still {
            content(4)
        } else {
            TimelineView(.animation(minimumInterval: 1 / fps)) { ctx in
                content(ctx.date.timeIntervalSinceReferenceDate)
            }
        }
    }
}

/// Concentric rings coming in from the top and bottom edges, slowly rippling outwards,
/// breathing and drifting, blurred into soft bands.
struct WrappedRipples: View {
    let theme: WrappedTheme

    var body: some View {
        GeometryReader { g in
            let size = g.size
            let colors = theme.shapes
            WrappedMotion { t in
                Canvas { ctx, sz in
                    WrappedRipples.draw(&ctx, size: sz, colors: colors, t: t)
                }
                .blur(radius: max(14, size.width * 0.05))
            }
        }
    }

    static func draw(_ ctx: inout GraphicsContext, size: CGSize, colors: [Color], t: Double) {
        let w = size.width, h = size.height
        let breathe = 1 + 0.045 * sin(t * 2 * .pi / 7)
        let drift = CGFloat(sin(t * 2 * .pi / 13)) * w * 0.06
        let maxR = h * 0.5 * CGFloat(breathe)
        let rings = 8
        let step = maxR / CGFloat(rings)
        let phase = CGFloat((t / 2.8).truncatingRemainder(dividingBy: Double(colors.count)))
        let centres = [CGPoint(x: w * 0.5 + drift, y: -h * 0.17), CGPoint(x: w * 0.5 - drift, y: h * 1.17)]
        for (e, centre) in centres.enumerated() {
            for i in 0..<(rings + colors.count) {
                let r = (CGFloat(i) + phase) * step
                if r <= 1 || r > maxR { continue }
                let fade = Double(1 - pow(r / maxR, 2.2))
                let colour = colors[(i + e) % colors.count]
                let rect = CGRect(x: centre.x - r, y: centre.y - r, width: r * 2, height: r * 2)
                ctx.stroke(Path(ellipseIn: rect), with: .color(colour.opacity(0.92 * fade)), lineWidth: step * 0.58)
            }
        }
    }
}

/// Three slow spiral arms turning around the middle, for transition slides.
struct WrappedSwirl: View {
    let theme: WrappedTheme

    var body: some View {
        GeometryReader { g in
            let size = g.size
            let colors = theme.shapes
            WrappedMotion { t in
                Canvas { ctx, sz in
                    let c = CGPoint(x: sz.width / 2, y: sz.height / 2)
                    let reach = max(sz.width, sz.height) * 0.62
                    let turn = t * 0.16
                    for (k, colour) in colors.enumerated() {
                        var p = Path()
                        let base = Double(k) * 2 * .pi / Double(colors.count) + turn
                        for s in 0...90 {
                            let f = Double(s) / 90
                            let a = base + f * 2.6 * .pi
                            let r = CGFloat(f) * reach * CGFloat(1 + 0.05 * sin(t * 0.9 + Double(k)))
                            let pt = CGPoint(x: c.x + CGFloat(cos(a)) * r, y: c.y + CGFloat(sin(a)) * r * 1.15)
                            if s == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                        }
                        ctx.stroke(p, with: .color(colour.opacity(0.85)), style: StrokeStyle(lineWidth: sz.width * 0.13, lineCap: .round, lineJoin: .round))
                    }
                    let hole = sz.width * 0.16
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - hole, y: c.y - hole, width: hole * 2, height: hole * 2)), with: .color(WrappedTheme.ground.opacity(0.9)))
                }
                .blur(radius: max(18, size.width * 0.07))
            }
        }
    }
}

/// The cover fills the screen, slightly zoomed and drifting, darkened where the text sits.
struct WrappedCoverBackground: View {
    let url: String

    var body: some View {
        GeometryReader { g in
            WrappedMotion(fps: 30) { t in
                WrappedArt(url: Covers.large(url), radius: 0)
                    .frame(width: g.size.width, height: g.size.height)
                    .scaleEffect(1.16 + 0.03 * CGFloat(sin(t * 2 * .pi / 14)))
                    .offset(x: CGFloat(sin(t * 2 * .pi / 17)) * g.size.width * 0.035,
                            y: CGFloat(cos(t * 2 * .pi / 19)) * g.size.height * 0.02)
            }
            .frame(width: g.size.width, height: g.size.height)
            .clipped()
            .overlay(
                LinearGradient(stops: [
                    .init(color: Color.black.opacity(0.35), location: 0),
                    .init(color: Color.black.opacity(0.05), location: 0.22),
                    .init(color: Color.black.opacity(0.1), location: 0.42),
                    .init(color: Color.black.opacity(0.78), location: 0.72),
                    .init(color: Color.black.opacity(0.94), location: 1),
                ], startPoint: .top, endPoint: .bottom)
            )
        }
    }
}

// MARK: images

/// Artwork that draws straight from memory when it is already loaded, so a shared
/// picture made with ImageRenderer has its covers; otherwise loads like Artwork.
struct WrappedArt: View {
    let url: String
    var radius: CGFloat = 10
    var round = false

    var body: some View {
        let shape = round ? AnyShape(Circle()) : AnyShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        ZStack {
            Color(hex: 0x1E1E1E)
            if let img = WrappedArt.cached(url) {
                Image(uiImage: img).resizable().scaledToFill()
            } else if !url.isEmpty {
                RemoteImage(url: url)
            }
        }
        .clipShape(shape)
    }

    static func cached(_ url: String) -> UIImage? {
        guard !url.isEmpty, let u = URL(string: Covers.absolute(url)) else { return nil }
        return ImageCache.shared.cached(u)
    }

    /// Loads every picture first, so ImageRenderer finds them in memory.
    static func preload(_ urls: [String]) async {
        await withTaskGroup(of: Void.self) { g in
            for s in Set(urls) where !s.isEmpty {
                guard let u = URL(string: Covers.absolute(s)) else { continue }
                g.addTask { _ = await ImageCache.shared.image(u) }
            }
        }
    }
}

// MARK: text and motion

extension View {
    /// Host Grotesk, very bold and tight, in the slide's headline colour.
    func wrappedHeadline(_ size: CGFloat, lines: Int = 3) -> some View {
        modifier(WrappedHeadlineStyle(size: size, lines: lines))
    }

    /// Figtree body text, white at 80%.
    func wrappedCopy(_ size: CGFloat = 18, weight: Int = 500) -> some View {
        font(sans: size, weight).foregroundStyle(Color.white.opacity(0.8)).multilineTextAlignment(.center)
    }

    /// Fades and slides in when the slide appears.
    func wrappedIn(_ delay: Double = 0, x: CGFloat = 0, y: CGFloat = 18, scale: CGFloat = 1) -> some View {
        modifier(WrappedAppear(delay: delay, x: x, y: y, scale: scale))
    }

    /// The part of a slide that shows once the story reaches `step` ("then" in the spec).
    func wrappedThen(_ step: Int, _ at: Int = 1, y: CGFloat = 16, delay: Double = 0) -> some View {
        modifier(WrappedThenStep(on: step >= at, y: y, delay: delay))
    }

    func wrappedShadow() -> some View {
        shadow(color: Color.black.opacity(0.45), radius: 22, y: 12)
    }
}

private struct WrappedHeadlineStyle: ViewModifier {
    let size: CGFloat
    let lines: Int
    @Environment(\.wrappedInk) private var ink

    func body(content: Content) -> some View {
        content
            .font(display: size, 800)
            .tracking(-size * 0.035)
            .foregroundStyle(ink)
            .multilineTextAlignment(.center)
            .lineLimit(lines)
            .minimumScaleFactor(0.5)
    }
}

private struct WrappedAppear: ViewModifier {
    let delay: Double
    let x: CGFloat
    let y: CGFloat
    let scale: CGFloat
    @Environment(\.wrappedStill) private var still
    @State private var shown = false

    func body(content: Content) -> some View {
        let on = shown || still
        content
            .opacity(on ? 1 : 0)
            .scaleEffect(on ? 1 : scale)
            .offset(x: on ? 0 : x, y: on ? 0 : y)
            .onAppear {
                if still { return }
                withAnimation(.spring(response: 0.6, dampingFraction: 0.82).delay(delay)) { shown = true }
            }
    }
}

private struct WrappedThenStep: ViewModifier {
    let on: Bool
    let y: CGFloat
    let delay: Double

    func body(content: Content) -> some View {
        content
            .opacity(on ? 1 : 0)
            .offset(y: on ? 0 : y)
            .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(on ? delay : 0), value: on)
    }
}
