import SwiftUI

// MARK: 23 place intro

struct WrappedPlaceIntroSlide: View {
    let step: Int
    let size: CGSize
    @Environment(\.wrappedInk) private var ink

    var body: some View {
        let w = min(size.width * 0.78, size.height * 0.48)
        let h = min(w * 1.45, size.height * 0.68)
        WrappedColumn(spacing: 0) {
            ZStack {
                WrappedGate(tint: ink)
                Text("We booked you a one-way ticket to your listening place")
                    .wrappedHeadline(32, lines: 6)
                    .padding(.horizontal, w * 0.15)
            }
            .frame(width: w, height: h)
            .wrappedIn(0, y: 30, scale: 0.9)
            Text("Window seat, sorry.")
                .wrappedCopy(21)
                .padding(.top, 24)
                .wrappedThen(step)
        }
    }
}

// MARK: 24 listening place

struct WrappedPlaceSlide: View {
    @ObservedObject var model: WrappedStoryModel
    let step: Int

    var body: some View {
        let place = model.data.listeningPlace
        let songs = Array((place?.songs ?? []).prefix(3))
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                Text("Your listening place").wrappedCopy(20, weight: 700).wrappedIn(0)
                Text(verbatim: place?.title ?? "").wrappedHeadline(40, lines: 3).wrappedIn(0.1)
            }
            .allowsHitTesting(false)
            Spacer(minLength: 12)
            VStack(spacing: 12) {
                ForEach(Array(songs.enumerated()), id: \.offset) { i, s in
                    WrappedPlaceSong(song: s, index: i, playing: model.placeSong == i) { model.placeSong = i }
                        .wrappedIn(0.45 + Double(i) * 0.25, x: i % 2 == 0 ? -70 : 70, y: 0)
                }
            }
            Spacer(minLength: 12)
            if let line = place?.line {
                Text(verbatim: line).wrappedCopy(18).wrappedThen(step).allowsHitTesting(false)
            }
        }
        .padding(.bottom, 4)
    }
}

/// A small floating card for one of the place's songs; tapping plays it.
private struct WrappedPlaceSong: View {
    let song: WrappedSongRef
    let index: Int
    let playing: Bool
    let action: () -> Void

    var body: some View {
        WrappedMotion(fps: 30) { t in
            Button(action: action) {
                HStack(spacing: 12) {
                    WrappedArt(url: song.cover, radius: 6).frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: song.name).font(sans: 15, 700).foregroundStyle(Color.white).lineLimit(1)
                        Text(verbatim: song.artist).font(sans: 13, 500).foregroundStyle(Color.white.opacity(0.75)).lineLimit(1)
                    }
                    Spacer(minLength: 6)
                    if playing { WrappedBarsIcon(tint: Color.white) }
                }
                .padding(10)
                .frame(maxWidth: 300)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.black.opacity(playing ? 0.6 : 0.42)))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(playing ? 0.55 : 0.18), lineWidth: playing ? 1.5 : 1))
                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(PressStyle())
            .offset(x: CGFloat(index % 2 == 0 ? -18 : 18), y: CGFloat(5 * sin(t * 1.3 + Double(index) * 1.7)))
            .rotationEffect(.degrees(index % 2 == 0 ? -2 : 2))
        }
        .accessibilityLabel(Text(verbatim: "\(song.name), \(song.artist)"))
    }
}

// MARK: scenes

/// The listening place drawn as a scene: soft shapes and gradients, no photos.
struct WrappedScene: View {
    let kind: String

    var body: some View {
        ZStack {
            switch WrappedSceneKind(kind) {
            case .rave: WrappedRaveScene()
            case .nightbus: WrappedNightBusScene()
            case .shower: WrappedShowerScene()
            case .hammock: WrappedHammockScene()
            case .carpark: WrappedCarParkScene()
            case .rooftop: WrappedRooftopScene()
            case .kitchen: WrappedKitchenScene()
            case .rollerdisco: WrappedRollerDiscoScene()
            case .festival: WrappedFestivalScene()
            case .other: WrappedRipples(theme: .coral)
            }
            LinearGradient(stops: [
                .init(color: Color.black.opacity(0.55), location: 0),
                .init(color: Color.black.opacity(0.1), location: 0.32),
                .init(color: Color.black.opacity(0.05), location: 0.6),
                .init(color: Color.black.opacity(0.6), location: 1),
            ], startPoint: .top, endPoint: .bottom)
        }
    }
}

/// The nine places the server sends; anything else gets the plain coral ripples.
enum WrappedSceneKind: String {
    case rave, nightbus, shower, hammock, carpark, rooftop, kitchen, rollerdisco, festival, other

    init(_ kind: String) {
        let k = String(kind.lowercased().filter { $0.isLetter })
        self = WrappedSceneKind(rawValue: k) ?? .other
    }
}

/// Little things that drift upwards (steam, bubbles, fireflies) or fall (water).
private struct WrappedParticles: View {
    let count: Int
    let color: Color
    var size: ClosedRange<CGFloat> = 4...10
    var speed: Double = 0.06
    var rising = true
    var twinkle = false
    var region = CGRect(x: 0, y: 0, width: 1, height: 1)

    var body: some View {
        WrappedMotion { t in
            Canvas { ctx, sz in
                for i in 0..<count {
                    let seed = Double(i) * 12.9898
                    let fx = (sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1)
                    let rx = abs(fx)
                    let ry = abs((sin(seed * 1.7) * 24634.6345).truncatingRemainder(dividingBy: 1))
                    var p = (ry + t * speed * (0.6 + rx)).truncatingRemainder(dividingBy: 1)
                    if rising { p = 1 - p }
                    let x = sz.width * (region.minX + region.width * CGFloat(rx)) + CGFloat(sin(t * 0.8 + seed)) * (speed > 0 ? 8 : 0)
                    let y = sz.height * (region.minY + region.height * CGFloat(p))
                    let s = size.lowerBound + (size.upperBound - size.lowerBound) * CGFloat(ry)
                    let a = twinkle ? 0.25 + 0.75 * abs(sin(t * 2 + seed)) : 0.9
                    ctx.fill(Path(ellipseIn: CGRect(x: x - s / 2, y: y - s / 2, width: s, height: s)), with: .color(color.opacity(a)))
                }
            }
        }
    }
}

/// A row of dark figures, heads bobbing, arms swaying overhead when `arms` is on.
private struct WrappedCrowd: View {
    let color: Color
    var arms = false
    var count = 9

    var body: some View {
        WrappedMotion { t in
            Canvas { ctx, size in
                for i in 0..<count {
                    let x = size.width * (CGFloat(i) + 0.5) / CGFloat(count)
                    let bob = CGFloat(abs(sin(t * 2.6 + Double(i) * 0.9))) * 8
                    let head = size.height * 0.84 - bob
                    if arms {
                        let sway = sin(t * 1.8 + Double(i) * 0.7) * 0.35
                        for side in [-1.0, 1.0] {
                            let shoulder = CGPoint(x: x + CGFloat(side) * 18, y: head + 26)
                            let a = -Double.pi / 2 + side * 0.45 + sway
                            var arm = Path()
                            arm.move(to: shoulder)
                            arm.addLine(to: CGPoint(x: shoulder.x + CGFloat(cos(a)) * 54, y: shoulder.y + CGFloat(sin(a)) * 54))
                            ctx.stroke(arm, with: .color(color), style: StrokeStyle(lineWidth: 9, lineCap: .round))
                        }
                    }
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 15, y: head - 15, width: 30, height: 32)), with: .color(color))
                    ctx.fill(Path(roundedRect: CGRect(x: x - 28, y: head + 14, width: 56, height: size.height), cornerRadius: 22),
                             with: .color(color))
                }
            }
        }
    }
}

/// Dark towers with warm lit windows along the bottom of the frame.
private struct WrappedSkyline: View {
    let color: Color
    let top: CGFloat
    private static let towers: [(CGFloat, CGFloat)] = [
        (0.0, 0.5), (0.1, 0.72), (0.2, 0.42), (0.3, 0.86), (0.42, 0.56), (0.52, 1.0), (0.64, 0.48), (0.74, 0.78), (0.86, 0.52), (0.95, 0.66),
    ]

    var body: some View {
        WrappedMotion(fps: 4) { t in
            Canvas { ctx, size in
                let span = size.height - size.height * top
                for (i, tw) in WrappedSkyline.towers.enumerated() {
                    let x = size.width * tw.0 - 6
                    let y0 = size.height - span * tw.1
                    let bw = size.width * 0.13
                    ctx.fill(Path(CGRect(x: x, y: y0, width: bw, height: size.height - y0)), with: .color(color))
                    var row = 0
                    var y = y0 + 12
                    while y < size.height - 10 {
                        for col in 0..<3 {
                            if (i * 7 + row * 3 + col * 5 + Int(t / 3) * (i % 2)) % 4 == 0 {
                                let r = CGRect(x: x + 8 + CGFloat(col) * (bw - 16) / 3, y: y, width: (bw - 16) / 3 - 4, height: 8)
                                ctx.fill(Path(r), with: .color(Color(hex: 0xFFD36E).opacity(0.85)))
                            }
                        }
                        row += 1
                        y += 18
                    }
                }
            }
        }
    }
}

/// A sagging string of warm bulbs that twinkle.
private struct WrappedFairyLights: View {
    var body: some View {
        WrappedMotion { t in
            Canvas { ctx, size in
                let left = CGPoint(x: -10, y: size.height * 0.12)
                let right = CGPoint(x: size.width + 10, y: size.height * 0.1)
                let control = CGPoint(x: size.width * 0.5, y: size.height * 0.24)
                var wire = Path()
                wire.move(to: left)
                wire.addQuadCurve(to: right, control: control)
                ctx.stroke(wire, with: .color(Color.white.opacity(0.25)), lineWidth: 1.5)
                for k in 0..<12 {
                    let f = (CGFloat(k) + 0.5) / 12
                    let x = (1 - f) * (1 - f) * left.x + 2 * (1 - f) * f * control.x + f * f * right.x
                    let y = (1 - f) * (1 - f) * left.y + 2 * (1 - f) * f * control.y + f * f * right.y + 5
                    let a = 0.45 + 0.55 * abs(sin(t * 1.5 + Double(k)))
                    let glow = CGRect(x: x - 9, y: y - 9, width: 18, height: 18)
                    ctx.fill(Path(ellipseIn: glow), with: .color(Color(hex: 0xFFD36E).opacity(0.25 * a)))
                    ctx.fill(Path(ellipseIn: glow.insetBy(dx: 5, dy: 5)), with: .color(Color(hex: 0xFFE9A8).opacity(a)))
                }
            }
        }
    }
}

/// Drops running down inside `region` (in the scene's own points).
private struct WrappedRain: View {
    let region: CGRect

    var body: some View {
        WrappedMotion { t in
            Canvas { ctx, _ in
                for i in 0..<40 {
                    let seed = Double(i) * 9.17
                    let rx = abs((sin(seed) * 437.585).truncatingRemainder(dividingBy: 1))
                    let speed = 0.05 + 0.12 * abs(sin(seed * 1.9))
                    let p = (abs(cos(seed)) + t * speed).truncatingRemainder(dividingBy: 1)
                    let x = region.minX + region.width * CGFloat(rx)
                    let y = region.minY + region.height * CGFloat(p)
                    var trail = Path()
                    trail.move(to: CGPoint(x: x, y: y - 18))
                    trail.addLine(to: CGPoint(x: x, y: y))
                    ctx.stroke(trail, with: .color(Color.white.opacity(0.18)), lineWidth: 2)
                    ctx.fill(Path(ellipseIn: CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 6)), with: .color(Color.white.opacity(0.55)))
                }
            }
        }
    }
}

// MARK: the nine places

/// A sweaty basement rave: lasers sweeping from the ceiling over a swaying crowd.
private struct WrappedRaveScene: View {
    private static let beams = [Color(hex: 0xFF4FD8), Color(hex: 0xB78CFF), Color(hex: 0xFF5A9E), Color(hex: 0x7C4DFF)]

    var body: some View {
        GeometryReader { g in
            let h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0x12051F), Color(hex: 0x3A0F4F), Color(hex: 0x5A1450)], startPoint: .top, endPoint: .bottom)
                Ellipse()
                    .fill(Color(hex: 0xFF4FD8).opacity(0.3))
                    .frame(width: g.size.width * 1.2, height: h * 0.4)
                    .position(x: g.size.width / 2, y: h * 0.55)
                    .blur(radius: 50)
                WrappedMotion { t in
                    Canvas { ctx, size in
                        var beams: [(Path, Color)] = []
                        for i in 0..<10 {
                            let origin = CGPoint(x: size.width * (0.08 + 0.84 * CGFloat(i) / 9), y: -4)
                            let a = Double.pi / 2 + sin(t * 0.8 + Double(i) * 1.1) * 0.75
                            var p = Path()
                            p.move(to: origin)
                            p.addLine(to: CGPoint(x: origin.x + CGFloat(cos(a)) * size.height * 1.2, y: origin.y + CGFloat(sin(a)) * size.height * 1.2))
                            beams.append((p, WrappedRaveScene.beams[i % WrappedRaveScene.beams.count]))
                        }
                        ctx.drawLayer { layer in
                            layer.addFilter(.blur(radius: 7))
                            for (p, c) in beams { layer.stroke(p, with: .color(c.opacity(0.65)), lineWidth: 9) }
                        }
                        for (p, c) in beams { ctx.stroke(p, with: .color(c), lineWidth: 1.6) }
                    }
                }
                WrappedCrowd(color: Color(hex: 0x0B0312), arms: true, count: 8)
                RadialGradient(colors: [Color(hex: 0xFF4FD8).opacity(0.35), Color.clear], center: .bottom, startRadius: 0, endRadius: h * 0.4)
            }
        }
    }
}

/// The top deck of a night bus: city lights blurred behind a rainy window.
private struct WrappedNightBusScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let window = CGRect(x: w * 0.07, y: h * 0.14, width: w * 0.86, height: h * 0.5)
            ZStack {
                LinearGradient(colors: [Color(hex: 0x061032), Color(hex: 0x0E2258)], startPoint: .top, endPoint: .bottom)
                WrappedMotion { t in
                    Canvas { ctx, size in
                        for i in 0..<18 {
                            let seed = Double(i) * 3.7
                            let speed = 0.03 + 0.03 * abs(sin(seed))
                            let fx = (abs(sin(seed * 1.3)) + t * speed).truncatingRemainder(dividingBy: 1.3) - 0.15
                            let x = size.width * CGFloat(fx)
                            let y = size.height * CGFloat(0.18 + 0.42 * abs(sin(seed * 2.1)))
                            let r = CGFloat(12 + 26 * abs(sin(seed * 0.7)))
                            let c = i % 3 == 0 ? Color(hex: 0x5EF2F2) : Color(hex: 0xFFD36E)
                            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(c.opacity(0.7)))
                        }
                    }
                    .blur(radius: 14)
                }
                WrappedRain(region: window)
                Path { p in
                    p.addRect(CGRect(x: 0, y: 0, width: w, height: h))
                    p.addRoundedRect(in: window, cornerSize: CGSize(width: 26, height: 26))
                }
                .fill(Color(hex: 0x040817), style: FillStyle(eoFill: true))
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(Color(hex: 0x1C2C5E), lineWidth: 6)
                    .frame(width: window.width, height: window.height)
                    .position(x: window.midX, y: window.midY)
                Capsule()
                    .fill(Color(hex: 0x2A3A6E))
                    .frame(width: w * 0.86, height: 8)
                    .position(x: w / 2, y: window.maxY + 28)
                HStack(spacing: w * 0.06) {
                    RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color(hex: 0x16244F))
                    RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color(hex: 0x16244F))
                }
                .frame(width: w * 0.86, height: h * 0.2)
                .position(x: w / 2, y: h * 0.94)
            }
        }
    }
}

/// A bathroom with a perfect echo: peach tiles, a chrome shower head, falling water, a mint glow.
private struct WrappedShowerScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0xFFC4AE), Color(hex: 0xF59A86), Color(hex: 0xD9735F)], startPoint: .top, endPoint: .bottom)
                Canvas { ctx, size in
                    let tile = size.width / 6
                    var grid = Path()
                    var x: CGFloat = 0
                    while x <= size.width {
                        grid.move(to: CGPoint(x: x, y: 0))
                        grid.addLine(to: CGPoint(x: x, y: size.height))
                        x += tile
                    }
                    var y: CGFloat = 0
                    while y <= size.height {
                        grid.move(to: CGPoint(x: 0, y: y))
                        grid.addLine(to: CGPoint(x: size.width, y: y))
                        y += tile
                    }
                    ctx.stroke(grid, with: .color(Color.white.opacity(0.32)), lineWidth: 2)
                }
                Ellipse()
                    .fill(Color(hex: 0x2EE6A8).opacity(0.6))
                    .frame(width: w * 0.95, height: h * 0.14)
                    .position(x: w * 0.62, y: h * 0.94)
                    .blur(radius: 26)
                WrappedMotion { t in
                    Canvas { ctx, size in
                        let head = CGPoint(x: size.width * 0.72, y: size.height * 0.2)
                        for i in 0..<34 {
                            let seed = Double(i) * 7.31
                            let spread = CGFloat(sin(seed)) * size.width * 0.14
                            let p = CGFloat((t * 0.9 + abs(sin(seed * 3.1))).truncatingRemainder(dividingBy: 1))
                            let y = head.y + 20 + p * size.height * 0.72
                            let x = head.x + spread * (0.4 + p)
                            var streak = Path()
                            streak.move(to: CGPoint(x: x, y: y))
                            streak.addLine(to: CGPoint(x: x + spread * 0.02, y: y + 22))
                            ctx.stroke(streak, with: .color(Color.white.opacity(0.8 * Double(1 - p * 0.6))), lineWidth: 2)
                        }
                    }
                }
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0xF4F8FA), Color(hex: 0x8FA2AC)], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.32, height: 10)
                    .rotationEffect(.degrees(-28))
                    .position(x: w * 0.86, y: h * 0.13)
                Ellipse()
                    .fill(LinearGradient(colors: [Color(hex: 0xFFFFFF), Color(hex: 0x7C8F99)], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.24, height: w * 0.08)
                    .rotationEffect(.degrees(-14))
                    .position(x: w * 0.72, y: h * 0.19)
                ForEach(0..<3, id: \.self) { i in
                    Ellipse()
                        .fill(Color.white.opacity(0.22))
                        .frame(width: w * 0.7, height: h * 0.16)
                        .position(x: w * (0.2 + CGFloat(i) * 0.3), y: h * (0.62 - CGFloat(i % 2) * 0.18))
                        .blur(radius: 40)
                }
            }
        }
    }
}

/// A hammock somewhere warm: orange sky, a big setting sun, a hammock slung from a palm.
private struct WrappedHammockScene: View {
    private static let dark = Color(hex: 0x3A1420)

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0xFF5A36), Color(hex: 0xFF8A3D), Color(hex: 0xFFC46B)],
                               startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.66))
                Circle()
                    .fill(Color(hex: 0xFFE9A6))
                    .frame(width: w * 0.66, height: w * 0.66)
                    .shadow(color: Color(hex: 0xFFE07A), radius: 50)
                    .position(x: w * 0.42, y: h * 0.6)
                Rectangle()
                    .fill(LinearGradient(colors: [Color(hex: 0xE0603A), Color(hex: 0x8A2E3A)], startPoint: .top, endPoint: .bottom))
                    .frame(width: w, height: h * 0.36)
                    .position(x: w / 2, y: h * 0.84)
                WrappedMotion { t in
                    Canvas { ctx, size in
                        let dark = WrappedHammockScene.dark
                        for k in 0..<4 {
                            let y = size.height * (0.69 + CGFloat(k) * 0.035)
                            let half = size.width * (0.2 - CGFloat(k) * 0.035)
                            var glint = Path()
                            glint.move(to: CGPoint(x: size.width * 0.42 - half, y: y))
                            glint.addLine(to: CGPoint(x: size.width * 0.42 + half, y: y))
                            ctx.stroke(glint, with: .color(Color(hex: 0xFFE9A6).opacity(0.55)), lineWidth: 3)
                        }
                        let top = CGPoint(x: size.width * 0.76, y: size.height * 0.3)
                        var trunk = Path()
                        trunk.move(to: CGPoint(x: size.width * 0.9, y: size.height))
                        trunk.addQuadCurve(to: top, control: CGPoint(x: size.width * 0.98, y: size.height * 0.6))
                        ctx.stroke(trunk, with: .color(dark), style: StrokeStyle(lineWidth: 18, lineCap: .round))
                        for k in 0..<7 {
                            let a = -Double.pi + Double(k) * Double.pi / 6 + sin(t * 0.6 + Double(k)) * 0.05
                            let len = size.width * 0.3
                            let tip = CGPoint(x: top.x + CGFloat(cos(a)) * len, y: top.y + CGFloat(sin(a)) * len * 0.7 + len * 0.25)
                            let mid = CGPoint(x: (top.x + tip.x) / 2, y: (top.y + tip.y) / 2)
                            var leaf = Path()
                            leaf.move(to: top)
                            leaf.addQuadCurve(to: tip, control: CGPoint(x: mid.x, y: mid.y - 22))
                            leaf.addQuadCurve(to: top, control: CGPoint(x: mid.x, y: mid.y + 6))
                            ctx.fill(leaf, with: .color(dark))
                        }
                        let sway = CGFloat(sin(t * 0.9)) * 8
                        let anchor = CGPoint(x: size.width * 0.8, y: size.height * 0.56)
                        let far = CGPoint(x: -size.width * 0.05, y: size.height * 0.52)
                        for k in 0..<3 {
                            var band = Path()
                            band.move(to: CGPoint(x: anchor.x, y: anchor.y + CGFloat(k) * 6))
                            band.addQuadCurve(to: CGPoint(x: far.x, y: far.y + CGFloat(k) * 6),
                                              control: CGPoint(x: size.width * 0.38, y: size.height * 0.76 + sway + CGFloat(k) * 6))
                            ctx.stroke(band, with: .color(dark.opacity(k == 1 ? 1 : 0.7)), lineWidth: k == 1 ? 12 : 3)
                        }
                    }
                }
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h * 0.9))
                    p.addQuadCurve(to: CGPoint(x: w, y: h * 0.88), control: CGPoint(x: w * 0.5, y: h * 0.84))
                    p.addLine(to: CGPoint(x: w, y: h))
                    p.addLine(to: CGPoint(x: 0, y: h))
                    p.closeSubpath()
                }
                .fill(Color(hex: 0x2A0F18))
            }
        }
    }
}

/// An empty car park at 3am: three lamp posts with soft cones of light over slanted bays.
private struct WrappedCarParkScene: View {
    private static let lamps: [CGFloat] = [0.18, 0.52, 0.86]

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let ground = h * 0.56
            let floorY = h * 0.82
            let lampTop = h * 0.26
            ZStack {
                LinearGradient(colors: [Color(hex: 0x040408), Color(hex: 0x0B0B12)], startPoint: .top, endPoint: .bottom)
                Rectangle()
                    .fill(Color(hex: 0x121219))
                    .frame(width: w, height: h - ground)
                    .position(x: w / 2, y: ground + (h - ground) / 2)
                Canvas { ctx, size in
                    var bays = Path()
                    for i in -3..<10 {
                        let x0 = size.width * CGFloat(i) * 0.16
                        bays.move(to: CGPoint(x: x0, y: size.height))
                        bays.addLine(to: CGPoint(x: x0 + size.width * 0.22, y: ground + size.height * 0.04))
                    }
                    bays.move(to: CGPoint(x: 0, y: ground + size.height * 0.04))
                    bays.addLine(to: CGPoint(x: size.width, y: ground + size.height * 0.04))
                    ctx.stroke(bays, with: .color(Color.white.opacity(0.22)), lineWidth: 3)
                }
                WrappedMotion(fps: 12) { t in
                    Canvas { ctx, size in
                        for (k, fx) in WrappedCarParkScene.lamps.enumerated() {
                            let x = size.width * fx
                            let flicker = k == 1 ? 0.75 + 0.25 * abs(sin(t * 7)) * abs(sin(t * 2.3)) : 1
                            var cone = Path()
                            cone.move(to: CGPoint(x: x - 6, y: lampTop + 8))
                            cone.addLine(to: CGPoint(x: x + 6, y: lampTop + 8))
                            cone.addLine(to: CGPoint(x: x + size.width * 0.17, y: floorY))
                            cone.addLine(to: CGPoint(x: x - size.width * 0.17, y: floorY))
                            cone.closeSubpath()
                            ctx.fill(cone, with: .linearGradient(
                                Gradient(colors: [Color(hex: 0xFFD36E).opacity(0.38 * flicker), Color(hex: 0xFFD36E).opacity(0)]),
                                startPoint: CGPoint(x: x, y: lampTop), endPoint: CGPoint(x: x, y: floorY)))
                            ctx.drawLayer { layer in
                                layer.addFilter(.blur(radius: 14))
                                layer.fill(Path(ellipseIn: CGRect(x: x - size.width * 0.17, y: floorY - 16, width: size.width * 0.34, height: 32)),
                                           with: .color(Color(hex: 0xFFD36E).opacity(0.3 * flicker)))
                            }
                            ctx.fill(Path(CGRect(x: x - 3, y: lampTop, width: 6, height: floorY - lampTop)), with: .color(Color(hex: 0x2A2A33)))
                            ctx.fill(Path(roundedRect: CGRect(x: x - 16, y: lampTop - 6, width: 32, height: 12), cornerRadius: 6),
                                     with: .color(Color(hex: 0x3A3A44)))
                            ctx.fill(Path(ellipseIn: CGRect(x: x - 10, y: lampTop + 2, width: 20, height: 6)),
                                     with: .color(Color(hex: 0xFFE7A0).opacity(flicker)))
                        }
                    }
                }
            }
        }
    }
}

/// A rooftop at golden hour: orange to pink sky, a large sun, a dark skyline with lit windows.
private struct WrappedRooftopScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0xFF9A3C), Color(hex: 0xFF6B8A), Color(hex: 0xB83F7E)], startPoint: .top, endPoint: .bottom)
                Circle()
                    .fill(Color(hex: 0xFFE07A))
                    .frame(width: w * 0.72, height: w * 0.72)
                    .shadow(color: Color(hex: 0xFFE07A).opacity(0.8), radius: 40)
                    .position(x: w * 0.5, y: h * 0.56)
                WrappedSkyline(color: Color(hex: 0x1A0E24), top: 0.56)
                Rectangle()
                    .fill(Color(hex: 0x0E0814))
                    .frame(width: w, height: h * 0.14)
                    .position(x: w / 2, y: h * 0.93)
                Canvas { ctx, size in
                    var rail = Path()
                    rail.move(to: CGPoint(x: 0, y: size.height * 0.8))
                    rail.addLine(to: CGPoint(x: size.width, y: size.height * 0.8))
                    var x: CGFloat = 10
                    while x < size.width {
                        rail.move(to: CGPoint(x: x, y: size.height * 0.8))
                        rail.addLine(to: CGPoint(x: x, y: size.height * 0.86))
                        x += size.width / 9
                    }
                    ctx.stroke(rail, with: .color(Color(hex: 0x0E0814)), lineWidth: 4)
                }
            }
        }
    }
}

/// A slow dance in the kitchen: warm brown, fairy lights, a window and the worktop.
private struct WrappedKitchenScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0x2E1A10), Color(hex: 0x5A3622)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Color(hex: 0xFFB86B).opacity(0.45), Color.clear], center: UnitPoint(x: 0.2, y: 0.55),
                               startRadius: 0, endRadius: w * 0.7)
                ZStack {
                    LinearGradient(colors: [Color(hex: 0x0B1A3A), Color(hex: 0x2A3B72)], startPoint: .top, endPoint: .bottom)
                    Circle().fill(Color(hex: 0xFFF4C2)).frame(width: w * 0.09, height: w * 0.09).offset(x: w * 0.1, y: -h * 0.06)
                    WrappedParticles(count: 12, color: Color.white, size: 1.5...3, speed: 0, twinkle: true)
                    Rectangle().fill(Color(hex: 0xE8D2B0)).frame(width: 6)
                    Rectangle().fill(Color(hex: 0xE8D2B0)).frame(height: 6)
                    RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color(hex: 0xE8D2B0), lineWidth: 8)
                }
                .frame(width: w * 0.5, height: h * 0.26)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .position(x: w * 0.62, y: h * 0.38)
                WrappedFairyLights()
                Rectangle()
                    .fill(Color(hex: 0x4A2C1A))
                    .frame(width: w, height: h * 0.24)
                    .position(x: w / 2, y: h * 0.88)
                Canvas { ctx, size in
                    var doors = Path()
                    for k in 1..<4 {
                        let x = size.width * CGFloat(k) / 4
                        doors.move(to: CGPoint(x: x, y: size.height * 0.8))
                        doors.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    ctx.stroke(doors, with: .color(Color.black.opacity(0.3)), lineWidth: 2)
                    for k in 0..<4 {
                        let x = size.width * (CGFloat(k) + 0.5) / 4
                        ctx.fill(Path(roundedRect: CGRect(x: x - 12, y: size.height * 0.84, width: 24, height: 4), cornerRadius: 2),
                                 with: .color(Color(hex: 0xD9B98A)))
                    }
                }
                Rectangle()
                    .fill(LinearGradient(colors: [Color(hex: 0xC08A5C), Color(hex: 0x8A5A38)], startPoint: .top, endPoint: .bottom))
                    .frame(width: w, height: h * 0.05)
                    .position(x: w / 2, y: h * 0.775)
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color(hex: 0xF2E6D6)).frame(width: 30, height: 34)
                    Circle().stroke(Color(hex: 0xF2E6D6), lineWidth: 5).frame(width: 18, height: 18).offset(x: 18)
                }
                .position(x: w * 0.3, y: h * 0.735)
            }
        }
    }
}

/// A roller disco: a slowly spinning mirror ball, sparkles and a glowing rink.
private struct WrappedRollerDiscoScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let r = w * 0.13
            let ball = CGPoint(x: w / 2, y: h * 0.16)
            ZStack {
                LinearGradient(colors: [Color(hex: 0x140630), Color(hex: 0x3A0F72)], startPoint: .top, endPoint: .bottom)
                WrappedParticles(count: 36, color: Color.white, size: 2...5, speed: 0, twinkle: true,
                                 region: CGRect(x: 0, y: 0.05, width: 1, height: 0.65))
                WrappedParticles(count: 18, color: Color(hex: 0xFF7EB6), size: 2...4, speed: 0, twinkle: true,
                                 region: CGRect(x: 0, y: 0.1, width: 1, height: 0.6))
                Path { p in
                    p.move(to: CGPoint(x: ball.x, y: 0))
                    p.addLine(to: CGPoint(x: ball.x, y: ball.y - r))
                }
                .stroke(Color.white.opacity(0.4), lineWidth: 1.5)
                Circle()
                    .fill(RadialGradient(colors: [Color(hex: 0xF4F4F8), Color(hex: 0x8A8A9E), Color(hex: 0x3A3A4E)],
                                         center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: r * 1.4))
                    .frame(width: r * 2, height: r * 2)
                    .position(ball)
                WrappedMotion { t in
                    Canvas { ctx, _ in
                        let disc = Path(ellipseIn: CGRect(x: ball.x - r, y: ball.y - r, width: r * 2, height: r * 2))
                        ctx.clip(to: disc)
                        var facets = Path()
                        for k in 0..<10 {
                            let phase = (Double(k) / 10 + t * 0.06).truncatingRemainder(dividingBy: 1)
                            let xr = abs(r * CGFloat(sin((phase - 0.5) * Double.pi)))
                            facets.addEllipse(in: CGRect(x: ball.x - xr, y: ball.y - r, width: xr * 2, height: r * 2))
                        }
                        for k in 1..<6 {
                            let y = ball.y - r + r * 2 * CGFloat(k) / 6
                            facets.move(to: CGPoint(x: ball.x - r, y: y))
                            facets.addLine(to: CGPoint(x: ball.x + r, y: y))
                        }
                        ctx.stroke(facets, with: .color(Color.black.opacity(0.3)), lineWidth: 1)
                    }
                }
                ZStack {
                    Ellipse()
                        .fill(RadialGradient(colors: [Color(hex: 0xFF4FD8).opacity(0.45), Color(hex: 0x3D5AFE).opacity(0.2), Color.clear],
                                             center: .center, startRadius: 0, endRadius: w * 0.6))
                    Ellipse()
                        .stroke(LinearGradient(colors: [Color(hex: 0xFF4FD8), Color(hex: 0x5EF2F2)], startPoint: .leading, endPoint: .trailing),
                                lineWidth: 10)
                        .blur(radius: 8)
                    Ellipse()
                        .stroke(LinearGradient(colors: [Color(hex: 0xFF4FD8), Color(hex: 0x5EF2F2)], startPoint: .leading, endPoint: .trailing),
                                lineWidth: 3)
                    Ellipse().stroke(Color.white.opacity(0.15), lineWidth: 1.5).padding(28)
                }
                .frame(width: w * 1.15, height: h * 0.3)
                .position(x: w / 2, y: h * 0.9)
            }
        }
    }
}

/// A festival field with every stage at once: three coloured tents, flags and a crowd.
private struct WrappedFestivalScene: View {
    private static let stages: [(CGFloat, CGFloat, CGFloat, Color)] = [
        (0.2, 0.72, 0.38, Color(hex: 0xFF6B6B)), (0.56, 0.66, 0.3, Color(hex: 0xC6FF3D)), (0.86, 0.74, 0.34, Color(hex: 0x5EF2D6)),
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x160B3A), Color(hex: 0x4A1E72), Color(hex: 0xFF7A59)], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.66))
            WrappedMotion { t in
                Canvas { ctx, size in
                    ctx.fill(Path(CGRect(x: 0, y: size.height * 0.68, width: size.width, height: size.height * 0.32)), with: .color(Color(hex: 0x1A0E24)))
                    for (i, st) in WrappedFestivalScene.stages.enumerated() {
                        WrappedFestivalScene.stage(&ctx, size: size, t: t, index: i, x: st.0, base: st.1, width: st.2, color: st.3)
                    }
                    for k in 0..<4 {
                        let x = size.width * (0.08 + CGFloat(k) * 0.29)
                        let top = size.height * (0.4 + CGFloat(k % 2) * 0.05)
                        var pole = Path()
                        pole.move(to: CGPoint(x: x, y: size.height * 0.7))
                        pole.addLine(to: CGPoint(x: x, y: top))
                        ctx.stroke(pole, with: .color(Color(hex: 0x0A0612)), lineWidth: 3)
                        let wave = CGFloat(sin(t * 3 + Double(k))) * 5
                        var flag = Path()
                        flag.move(to: CGPoint(x: x, y: top))
                        flag.addQuadCurve(to: CGPoint(x: x + 34, y: top + 10 + wave), control: CGPoint(x: x + 16, y: top + wave))
                        flag.addLine(to: CGPoint(x: x, y: top + 22))
                        flag.closeSubpath()
                        ctx.fill(flag, with: .color(WrappedHolo.rainbow[(k * 2) % WrappedHolo.rainbow.count]))
                    }
                }
            }
            WrappedCrowd(color: Color(hex: 0x0A0612), count: 11)
        }
    }

    static func stage(_ ctx: inout GraphicsContext, size: CGSize, t: Double, index: Int, x fx: CGFloat, base fb: CGFloat, width fw: CGFloat, color: Color) {
        let x = size.width * fx, base = size.height * fb, tw = size.width * fw
        let th = tw * 0.9
        let eave = base - th * 0.55
        for b in 0..<2 {
            let a = -Double.pi / 2 + sin(t * 0.9 + Double(index) * 2 + Double(b) * 1.5) * 0.5
            var beam = Path()
            beam.move(to: CGPoint(x: x, y: eave))
            beam.addLine(to: CGPoint(x: x + CGFloat(cos(a)) * size.height, y: eave + CGFloat(sin(a)) * size.height))
            ctx.stroke(beam, with: .color(color.opacity(0.35)), lineWidth: 5)
        }
        var roof = Path()
        roof.move(to: CGPoint(x: x - tw * 0.6, y: eave))
        roof.addLine(to: CGPoint(x: x, y: base - th))
        roof.addLine(to: CGPoint(x: x + tw * 0.6, y: eave))
        roof.closeSubpath()
        ctx.fill(roof, with: .color(color))
        ctx.fill(Path(CGRect(x: x - tw / 2, y: eave, width: tw, height: base - eave)), with: .color(color.opacity(0.85)))
        ctx.fill(Path(CGRect(x: x - tw * 0.32, y: base - th * 0.45, width: tw * 0.64, height: th * 0.45)), with: .color(Color(hex: 0x120818)))
        ctx.fill(Path(CGRect(x: x - tw * 0.32, y: base - th * 0.45, width: tw * 0.64, height: th * 0.45)),
                 with: .color(color.opacity(0.18 + 0.15 * abs(sin(t * 4 + Double(index))))))
        for k in 0..<7 {
            let f = CGFloat(k) / 6
            let px = x - tw * 0.6 + tw * 1.2 * f
            let py = eave - (1 - abs(f * 2 - 1)) * (th * 0.45)
            let on = abs(sin(t * 6 + Double(k) + Double(index) * 1.7))
            ctx.fill(Path(ellipseIn: CGRect(x: px - 3, y: py - 3, width: 6, height: 6)), with: .color(Color.white.opacity(0.3 + 0.7 * on)))
        }
    }
}
