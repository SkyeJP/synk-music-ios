import SwiftUI
import UIKit

// Everything here is drawn in code: no pictures other than covers and the SYNK logo.

// MARK: logo

/// The SYNK logo in a ring that keeps rippling outwards.
struct WrappedLogoPulse: View {
    var size: CGFloat = 150
    var tint: Color = WrappedTheme.ripple.headline

    var body: some View {
        WrappedMotion { t in
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    let p = (t / 2.4 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                    Circle()
                        .stroke(tint.opacity(0.75 * (1 - p)), lineWidth: 3)
                        .frame(width: size * CGFloat(0.9 + p * 0.9), height: size * CGFloat(0.9 + p * 0.9))
                }
                Circle()
                    .fill(RadialGradient(colors: [tint.opacity(0.35), Color.clear], center: .center, startRadius: 0, endRadius: size * 0.6))
                    .frame(width: size * 1.2, height: size * 1.2)
                Image("SynkLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size * 0.82, height: size * 0.82)
                    .scaleEffect(1 + 0.04 * CGFloat(sin(t * 2 * .pi / 2.4)))
            }
            .frame(width: size * 1.9, height: size * 1.9)
        }
        .accessibilityHidden(true)
    }
}

/// The SYNK logo and address at the foot of shared pictures and summary cards.
struct WrappedSignature: View {
    var size: CGFloat = 26

    var body: some View {
        HStack(spacing: 8) {
            Image("SynkLogo").resizable().scaledToFit().frame(width: size, height: size)
            Text(verbatim: "synkmusic.co.uk")
                .font(sans: size * 0.5, 600)
                .foregroundStyle(Color.white.opacity(0.75))
        }
    }
}

// MARK: globe

/// A slowly spinning wireframe globe with a soft glow on the near side.
struct WrappedGlobe: View {
    var tint: Color

    var body: some View {
        WrappedMotion { t in
            Canvas { ctx, size in
                WrappedGlobe.draw(&ctx, size: size, t: t, tint: tint)
            }
        }
        .accessibilityHidden(true)
    }

    private static func draw(_ ctx: inout GraphicsContext, size: CGSize, t: Double, tint: Color) {
        let r = min(size.width, size.height) * 0.46
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let spin = t * 0.35
        let tilt = 0.38
        var front = Path()
        var back = Path()

        func point(_ lat: Double, _ lon: Double) -> (CGPoint, Double) {
            let x = cos(lat) * sin(lon + spin)
            let y = sin(lat)
            let z = cos(lat) * cos(lon + spin)
            let y2 = y * cos(tilt) - z * sin(tilt)
            let z2 = y * sin(tilt) + z * cos(tilt)
            return (CGPoint(x: c.x + CGFloat(x) * r, y: c.y - CGFloat(y2) * r), z2)
        }

        func line(_ f: (Double) -> (Double, Double)) {
            let n = 64
            var last = point(f(0).0, f(0).1)
            for i in 1...n {
                let (lat, lon) = f(Double(i) / Double(n))
                let next = point(lat, lon)
                if last.1 + next.1 >= 0 {
                    front.move(to: last.0); front.addLine(to: next.0)
                } else {
                    back.move(to: last.0); back.addLine(to: next.0)
                }
                last = next
            }
        }

        for k in 0..<12 {
            let lon = Double(k) * .pi / 6
            line { f in (-Double.pi / 2 + f * Double.pi, lon) }
        }
        for lat in [-60.0, -30, 0, 30, 60] {
            let a = lat * .pi / 180
            line { f in (a, f * 2 * Double.pi) }
        }
        ctx.stroke(back, with: .color(tint.opacity(0.22)), lineWidth: 1)
        ctx.drawLayer { layer in
            layer.addFilter(.blur(radius: 5))
            layer.stroke(front, with: .color(tint.opacity(0.55)), lineWidth: 4)
        }
        ctx.stroke(front, with: .color(tint.opacity(0.95)), lineWidth: 1.6)
        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(tint.opacity(0.7)), lineWidth: 1.6)
    }
}

// MARK: glossy shapes

struct WrappedHeartShape: Shape {
    func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var path = Path()
        path.move(to: p(0.5, 0.96))
        path.addCurve(to: p(0.0, 0.36), control1: p(0.2, 0.76), control2: p(0.0, 0.58))
        path.addCurve(to: p(0.5, 0.2), control1: p(0.0, 0.04), control2: p(0.38, 0.0))
        path.addCurve(to: p(1.0, 0.36), control1: p(0.62, 0.0), control2: p(1.0, 0.04))
        path.addCurve(to: p(0.5, 0.96), control1: p(1.0, 0.58), control2: p(0.8, 0.76))
        path.closeSubpath()
        return path
    }
}

/// A shape made to look like shiny plastic: an extruded side, a lit face and a highlight.
struct WrappedGlossy<S: Shape>: View {
    let shape: S
    let color: Color
    var depth: CGFloat = 0.1

    var body: some View {
        GeometryReader { g in
            let d = min(g.size.width, g.size.height) * depth
            ZStack {
                ForEach(0..<8, id: \.self) { i in
                    let f = CGFloat(8 - i) / 8
                    ZStack {
                        shape.fill(color)
                        shape.fill(Color.black.opacity(0.42))
                    }
                    .offset(x: d * 0.35 * f, y: d * f)
                }
                shape.fill(color)
                shape.fill(RadialGradient(colors: [Color.white.opacity(0.6), Color.white.opacity(0)], center: UnitPoint(x: 0.3, y: 0.22),
                                          startRadius: 0, endRadius: g.size.width * 0.7))
                shape.fill(LinearGradient(colors: [Color.clear, Color.black.opacity(0.3)], startPoint: .center, endPoint: .bottomTrailing))
                Ellipse()
                    .fill(Color.white.opacity(0.85))
                    .frame(width: g.size.width * 0.26, height: g.size.height * 0.12)
                    .rotationEffect(.degrees(-32))
                    .position(x: g.size.width * 0.3, y: g.size.height * 0.27)
                    .blur(radius: 2.5)
                    .mask { shape }
                shape.stroke(Color.white.opacity(0.35), lineWidth: 1.2)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// A heart-shaped box with a lid.
struct WrappedHeartBox: View {
    var body: some View {
        ZStack {
            WrappedGlossy(shape: WrappedHeartShape(), color: Color(hex: 0xFF5A7A), depth: 0.2)
            WrappedHeartShape()
                .stroke(Color(hex: 0xFFC2CF).opacity(0.8), lineWidth: 3)
                .padding(14)
                .offset(y: -2)
            WrappedHeartShape()
                .stroke(Color(hex: 0x9E1F3D).opacity(0.5), lineWidth: 2)
                .padding(10)
        }
        .accessibilityHidden(true)
    }
}

/// A heart padlock with its shackle and keyhole.
struct WrappedPadlockHeart: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack {
                Path { p in
                    p.addArc(center: CGPoint(x: w * 0.5, y: w * 0.34), radius: w * 0.22, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                }
                .stroke(LinearGradient(colors: [Color(hex: 0xF2F2F7), Color(hex: 0x8E8E99)], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: w * 0.08, lineCap: .round))
                .offset(y: -w * 0.02)
                WrappedGlossy(shape: WrappedHeartShape(), color: Color(hex: 0xFFC233), depth: 0.12)
                    .frame(width: w * 0.86, height: w * 0.86)
                    .position(x: w * 0.5, y: w * 0.6)
                ZStack {
                    Circle().fill(Color(hex: 0x5A3A00)).frame(width: w * 0.1, height: w * 0.1)
                    Capsule().fill(Color(hex: 0x5A3A00)).frame(width: w * 0.05, height: w * 0.14).offset(y: w * 0.06)
                }
                .position(x: w * 0.5, y: w * 0.58)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Two glossy cherries on joined stems with a leaf.
struct WrappedCherry: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack {
                Path { p in
                    p.move(to: CGPoint(x: w * 0.3, y: w * 0.62))
                    p.addQuadCurve(to: CGPoint(x: w * 0.58, y: w * 0.12), control: CGPoint(x: w * 0.36, y: w * 0.28))
                    p.move(to: CGPoint(x: w * 0.7, y: w * 0.56))
                    p.addQuadCurve(to: CGPoint(x: w * 0.58, y: w * 0.12), control: CGPoint(x: w * 0.72, y: w * 0.3))
                }
                .stroke(Color(hex: 0x5C8A2E), style: StrokeStyle(lineWidth: w * 0.035, lineCap: .round))
                WrappedGlossy(shape: Ellipse(), color: Color(hex: 0x6ED957), depth: 0.05)
                    .frame(width: w * 0.3, height: w * 0.3)
                    .scaleEffect(x: 1, y: 0.5)
                    .rotationEffect(.degrees(-28))
                    .position(x: w * 0.7, y: w * 0.14)
                cherry(w).position(x: w * 0.3, y: w * 0.74)
                cherry(w).position(x: w * 0.7, y: w * 0.68)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func cherry(_ w: CGFloat) -> some View {
        WrappedGlossy(shape: Circle(), color: Color(hex: 0xE8213F), depth: 0.06)
            .frame(width: w * 0.42, height: w * 0.42)
    }
}

// MARK: cube

/// A glossy cube turning slowly, with a different symbol on every face.
struct WrappedSymbolCube: View {
    let colors: [Color]

    var body: some View {
        WrappedMotion { t in
            Canvas { ctx, size in
                WrappedCube.draw(&ctx, size: size, t: t, colors: colors)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

private enum WrappedCube {
    struct V { var x, y, z: Double }

    static let corners = [V(x: -1, y: -1, z: -1), V(x: 1, y: -1, z: -1), V(x: 1, y: 1, z: -1), V(x: -1, y: 1, z: -1),
                          V(x: -1, y: -1, z: 1), V(x: 1, y: -1, z: 1), V(x: 1, y: 1, z: 1), V(x: -1, y: 1, z: 1)]
    /// Corners top left, top right, bottom right, bottom left as seen from outside, and the outward normal.
    static let faces: [([Int], V)] = [
        ([7, 6, 5, 4], V(x: 0, y: 0, z: 1)), ([6, 2, 1, 5], V(x: 1, y: 0, z: 0)), ([3, 2, 6, 7], V(x: 0, y: 1, z: 0)),
        ([2, 3, 0, 1], V(x: 0, y: 0, z: -1)), ([3, 7, 4, 0], V(x: -1, y: 0, z: 0)), ([4, 5, 1, 0], V(x: 0, y: -1, z: 0)),
    ]

    static func rotate(_ v: V, yaw: Double, pitch: Double) -> V {
        let x1 = v.x * cos(yaw) + v.z * sin(yaw)
        let z1 = -v.x * sin(yaw) + v.z * cos(yaw)
        let y2 = v.y * cos(pitch) - z1 * sin(pitch)
        let z2 = v.y * sin(pitch) + z1 * cos(pitch)
        return V(x: x1, y: y2, z: z2)
    }

    static func draw(_ ctx: inout GraphicsContext, size: CGSize, t: Double, colors: [Color]) {
        let yaw = t * 0.75
        let pitch = 0.5 + 0.18 * sin(t * 0.45)
        let scale = min(size.width, size.height) * 0.3
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let pts = corners.map { v -> (CGPoint, Double) in
            let r = rotate(v, yaw: yaw, pitch: pitch)
            let s = 5.0 / (5.0 - r.z)
            return (CGPoint(x: c.x + CGFloat(r.x * s) * scale, y: c.y - CGFloat(r.y * s) * scale), r.z)
        }
        let light = V(x: -0.35, y: 0.6, z: 0.72)
        var visible: [(Int, Double, Double)] = []
        for (i, f) in faces.enumerated() {
            let n = rotate(f.1, yaw: yaw, pitch: pitch)
            if n.z <= 0.02 { continue }
            let depth = f.0.reduce(0.0) { $0 + pts[$1].1 } / 4
            let lit = max(0, n.x * light.x + n.y * light.y + n.z * light.z)
            visible.append((i, depth, lit))
        }
        for (i, _, lit) in visible.sorted(by: { $0.1 < $1.1 }) {
            let q = faces[i].0.map { pts[$0].0 }
            var poly = Path()
            poly.addLines(q)
            poly.closeSubpath()
            let colour = colors.isEmpty ? Color.white : colors[i % colors.count]
            ctx.fill(poly, with: .color(colour))
            ctx.fill(poly, with: .color(Color.black.opacity(0.5 * (1 - lit))))
            ctx.fill(poly, with: .linearGradient(Gradient(colors: [Color.white.opacity(0.45 * lit), Color.white.opacity(0)]),
                                                 startPoint: q[0], endPoint: CGPoint(x: (q[2].x + q[0].x) / 2, y: (q[2].y + q[0].y) / 2)))
            let m = CGAffineTransform(a: q[1].x - q[0].x, b: q[1].y - q[0].y, c: q[3].x - q[0].x, d: q[3].y - q[0].y, tx: q[0].x, ty: q[0].y)
            ctx.fill(WrappedSymbols.path(i).applying(m), with: .color(Color.white.opacity(0.92)))
            ctx.stroke(poly, with: .color(Color.white.opacity(0.55)), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
        }
    }
}

/// Six symbols drawn in a unit square: heart, star, notes, bolt, moon and smile.
enum WrappedSymbols {
    static func path(_ i: Int) -> Path {
        switch i % 6 {
        case 0: return WrappedHeartShape().path(in: CGRect(x: 0.22, y: 0.24, width: 0.56, height: 0.52))
        case 1: return star
        case 2: return notes
        case 3: return bolt
        case 4: return moon
        default: return smile
        }
    }

    private static var star: Path {
        var p = Path()
        for k in 0..<10 {
            let a = -Double.pi / 2 + Double(k) * .pi / 5
            let r = k % 2 == 0 ? 0.32 : 0.14
            let pt = CGPoint(x: 0.5 + CGFloat(cos(a) * r), y: 0.53 + CGFloat(sin(a) * r))
            if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    private static var notes: Path {
        var p = Path()
        p.addEllipse(in: CGRect(x: 0.22, y: 0.62, width: 0.2, height: 0.15))
        p.addEllipse(in: CGRect(x: 0.56, y: 0.55, width: 0.2, height: 0.15))
        p.addRect(CGRect(x: 0.37, y: 0.28, width: 0.05, height: 0.42))
        p.addRect(CGRect(x: 0.71, y: 0.21, width: 0.05, height: 0.42))
        p.move(to: CGPoint(x: 0.37, y: 0.28))
        p.addLine(to: CGPoint(x: 0.76, y: 0.2))
        p.addLine(to: CGPoint(x: 0.76, y: 0.3))
        p.addLine(to: CGPoint(x: 0.37, y: 0.38))
        p.closeSubpath()
        return p
    }

    private static var bolt: Path {
        var p = Path()
        p.addLines([CGPoint(x: 0.58, y: 0.16), CGPoint(x: 0.3, y: 0.56), CGPoint(x: 0.48, y: 0.56), CGPoint(x: 0.4, y: 0.86),
                    CGPoint(x: 0.72, y: 0.44), CGPoint(x: 0.54, y: 0.44), CGPoint(x: 0.64, y: 0.16)])
        p.closeSubpath()
        return p
    }

    private static var moon: Path {
        let disc = Path(ellipseIn: CGRect(x: 0.2, y: 0.2, width: 0.6, height: 0.6))
        let bite = Path(ellipseIn: CGRect(x: 0.36, y: 0.12, width: 0.54, height: 0.54))
        return disc.subtracting(bite)
    }

    private static var smile: Path {
        var p = Path(ellipseIn: CGRect(x: 0.2, y: 0.2, width: 0.6, height: 0.6))
            .strokedPath(StrokeStyle(lineWidth: 0.06))
        p.addEllipse(in: CGRect(x: 0.36, y: 0.38, width: 0.08, height: 0.1))
        p.addEllipse(in: CGRect(x: 0.56, y: 0.38, width: 0.08, height: 0.1))
        var mouth = Path()
        mouth.addArc(center: CGPoint(x: 0.5, y: 0.52), radius: 0.16, startAngle: .degrees(20), endAngle: .degrees(160), clockwise: false)
        p.addPath(mouth.strokedPath(StrokeStyle(lineWidth: 0.06, lineCap: .round)))
        return p
    }
}

// MARK: smaller pieces

/// The oval boarding gate the listening place ticket sits in.
struct WrappedGate: View {
    let tint: Color

    var body: some View {
        ZStack {
            Capsule(style: .continuous)
                .fill(LinearGradient(colors: [tint.opacity(0.22), Color.black.opacity(0.35)], startPoint: .top, endPoint: .bottom))
            Capsule(style: .continuous)
                .stroke(tint.opacity(0.5), lineWidth: 10)
                .blur(radius: 8)
            Capsule(style: .continuous)
                .stroke(tint, lineWidth: 3)
            Capsule(style: .continuous)
                .stroke(Color.white.opacity(0.35), lineWidth: 1)
                .padding(12)
        }
        .accessibilityHidden(true)
    }
}

/// Record sleeves stacked at angles, each with its vinyl peeking out.
struct WrappedSleeveStack: View {
    let covers: [String]
    let side: CGFloat

    var body: some View {
        let list = Array(covers.prefix(4))
        let mid = Double(list.count - 1) / 2
        ZStack {
            ForEach(Array(list.enumerated().reversed()), id: \.offset) { i, c in
                let k = Double(i) - mid
                ZStack {
                    WrappedVinyl()
                        .frame(width: side * 0.94, height: side * 0.94)
                        .offset(x: side * 0.3)
                    WrappedArt(url: c, radius: 4)
                        .frame(width: side, height: side)
                        .wrappedShadow()
                }
                .rotationEffect(.degrees(k * 7))
                .offset(x: CGFloat(k) * side * 0.16 - side * 0.12, y: CGFloat(abs(k)) * side * 0.05)
                .wrappedIn(0.15 + Double(list.count - 1 - i) * 0.14, y: 60)
            }
        }
        .frame(width: side * 2, height: side * 1.3)
    }
}

struct WrappedVinyl: View {
    var body: some View {
        ZStack {
            Circle().fill(Color(hex: 0x0C0C0C))
            ForEach(0..<6, id: \.self) { i in
                Circle()
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
                    .padding(CGFloat(6 + i * 7))
            }
            Circle()
                .fill(AngularGradient(colors: [Color.white.opacity(0.0), Color.white.opacity(0.14), Color.white.opacity(0.0),
                                               Color.white.opacity(0.14), Color.white.opacity(0.0)], center: .center))
            Circle().fill(Color(hex: 0xFF6B6B)).padding(46)
            Circle().fill(Color.black).frame(width: 6, height: 6)
        }
    }
}

/// Four-point stars that twinkle around something.
struct WrappedSparkles: View {
    let tint: Color
    private static let spots: [(CGFloat, CGFloat, CGFloat)] = [
        (0.06, 0.12, 1), (0.92, 0.08, 0.7), (0.98, 0.42, 0.55), (0.02, 0.56, 0.6),
        (0.9, 0.86, 0.9), (0.12, 0.94, 0.7), (0.5, 0.0, 0.5), (0.55, 1.0, 0.55),
    ]

    var body: some View {
        GeometryReader { g in
            WrappedMotion { t in
                ZStack {
                    ForEach(0..<WrappedSparkles.spots.count, id: \.self) { i in
                        let s = WrappedSparkles.spots[i]
                        let twinkle = 0.35 + 0.65 * abs(sin(t * 1.6 + Double(i) * 1.3))
                        WrappedSparkleShape()
                            .fill(i % 2 == 0 ? tint : Color.white)
                            .frame(width: 30 * s.2, height: 30 * s.2)
                            .scaleEffect(CGFloat(twinkle))
                            .opacity(twinkle)
                            .position(x: g.size.width * s.0, y: g.size.height * s.1)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct WrappedSparkleShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY)
        let a = r.width / 2, b = r.width * 0.12
        p.move(to: CGPoint(x: c.x, y: c.y - a))
        p.addQuadCurve(to: CGPoint(x: c.x + a, y: c.y), control: CGPoint(x: c.x + b, y: c.y - b))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + a), control: CGPoint(x: c.x + b, y: c.y + b))
        p.addQuadCurve(to: CGPoint(x: c.x - a, y: c.y), control: CGPoint(x: c.x - b, y: c.y + b))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - a), control: CGPoint(x: c.x - b, y: c.y - b))
        p.closeSubpath()
        return p
    }
}

/// Two round faces side by side in a pulsing ring, for the audio twin.
struct WrappedTwinIcon: View {
    let colors: [Color]
    var size: CGFloat = 170

    var body: some View {
        WrappedMotion { t in
            ZStack {
                ForEach(0..<2, id: \.self) { i in
                    let p = (t / 2 + Double(i) / 2).truncatingRemainder(dividingBy: 1)
                    Circle()
                        .stroke(colors.first?.opacity(0.7 * (1 - p)) ?? Color.white, lineWidth: 3)
                        .frame(width: size * CGFloat(1 + p * 0.6), height: size * CGFloat(1 + p * 0.6))
                }
                Circle().fill(Color.white.opacity(0.08)).frame(width: size, height: size)
                HStack(spacing: -size * 0.12) {
                    WrappedTwinFace(color: colors.first ?? .white).frame(width: size * 0.46, height: size * 0.46)
                    WrappedTwinFace(color: colors.dropFirst().first ?? .white).frame(width: size * 0.46, height: size * 0.46)
                }
                .scaleEffect(1 + 0.05 * CGFloat(sin(t * 2 * .pi / 2)))
            }
            .frame(width: size * 1.6, height: size * 1.6)
        }
        .accessibilityHidden(true)
    }
}

private struct WrappedTwinFace: View {
    let color: Color

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack {
                Circle().fill(color)
                Circle().fill(RadialGradient(colors: [Color.white.opacity(0.45), Color.clear], center: UnitPoint(x: 0.3, y: 0.25),
                                             startRadius: 0, endRadius: w * 0.6))
                Circle().fill(Color.black.opacity(0.8)).frame(width: w * 0.12, height: w * 0.12).position(x: w * 0.36, y: w * 0.42)
                Circle().fill(Color.black.opacity(0.8)).frame(width: w * 0.12, height: w * 0.12).position(x: w * 0.64, y: w * 0.42)
                Path { p in
                    p.addArc(center: CGPoint(x: w * 0.5, y: w * 0.56), radius: w * 0.18, startAngle: .degrees(25), endAngle: .degrees(155), clockwise: false)
                }
                .stroke(Color.black.opacity(0.8), style: StrokeStyle(lineWidth: w * 0.06, lineCap: .round))
            }
        }
    }
}

/// The small moving bars that mark the genre playing.
struct WrappedBarsIcon: View {
    var tint: Color = .white

    var body: some View {
        WrappedMotion(fps: 20) { t in
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(0..<3, id: \.self) { i in
                    let h = 0.35 + 0.65 * abs(sin(t * (3.2 + Double(i) * 0.9) + Double(i)))
                    Capsule().fill(tint).frame(width: 4, height: 18 * CGFloat(h))
                }
            }
            .frame(width: 18, height: 18, alignment: .bottom)
        }
        .accessibilityHidden(true)
    }
}

// MARK: foil

/// A moving holographic rainbow, for trading card borders and the pack's foil.
struct WrappedHolo: View {
    var speed: Double = 50

    static let rainbow: [Color] = [Color(hex: 0xFF7EB6), Color(hex: 0xFFD36E), Color(hex: 0xC6FF3D), Color(hex: 0x5EF2D6),
                                   Color(hex: 0x6EA8FF), Color(hex: 0xB78CFF), Color(hex: 0xFF7EB6)]

    var body: some View {
        WrappedMotion { t in
            ZStack {
                AngularGradient(colors: WrappedHolo.rainbow, center: .center, angle: .degrees(t * speed))
                LinearGradient(stops: [
                    .init(color: Color.white.opacity(0), location: max(0, sheen(t) - 0.18)),
                    .init(color: Color.white.opacity(0.55), location: sheen(t)),
                    .init(color: Color.white.opacity(0), location: min(1, sheen(t) + 0.18)),
                ], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
    }

    private func sheen(_ t: Double) -> Double { 0.2 + 0.6 * (0.5 + 0.5 * sin(t * 0.9)) }
}

// MARK: playlist cover

/// "Your Top Songs {year}" drawn as a square cover over the year in large type.
struct WrappedPlaylistCover: View {
    let year: Int
    var theme: WrappedTheme = .ripple

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack(alignment: .topLeading) {
                WrappedTheme.ground
                Canvas { ctx, size in
                    let c = CGPoint(x: size.width * 0.85, y: size.height * 1.05)
                    for i in 0..<7 {
                        let r = size.width * (0.2 + CGFloat(i) * 0.17)
                        let colour = theme.shapes[i % theme.shapes.count]
                        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                                   with: .color(colour.opacity(0.9 - Double(i) * 0.1)), lineWidth: size.width * 0.09)
                    }
                }
                .blur(radius: w * 0.04)
                VStack(alignment: .leading, spacing: -w * 0.1) {
                    Text(verbatim: String(String(year).prefix(2)))
                    Text(verbatim: String(String(year).suffix(2)))
                }
                .font(display: w * 0.58, 800)
                .tracking(-w * 0.03)
                .foregroundStyle(theme.headline.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.3)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .padding(.leading, w * 0.04)
                .offset(y: w * 0.08)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Your Top Songs").font(display: w * 0.1, 800).tracking(-w * 0.003)
                    Text(verbatim: String(year)).font(display: w * 0.1, 800).foregroundStyle(theme.headline)
                }
                .foregroundStyle(Color.white)
                .padding(w * 0.07)
                Image("SynkLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: w * 0.14, height: w * 0.14)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(w * 0.06)
            }
            .clipShape(RoundedRectangle(cornerRadius: w * 0.04, style: .continuous))
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Your Top Songs \(year)"))
    }
}
