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
            case .shower: WrappedShowerScene()
            case .drive: WrappedDriveScene()
            case .beach: WrappedBeachScene()
            case .club: WrappedClubScene()
            case .bedroom: WrappedBedroomScene()
            case .city: WrappedCityScene()
            case .forest: WrappedForestScene()
            case .sky: WrappedSkyScene()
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

enum WrappedSceneKind {
    case shower, drive, beach, club, bedroom, city, forest, sky

    init(_ kind: String) {
        let k = kind.lowercased()
        func has(_ words: [String]) -> Bool { words.contains { k.contains($0) } }
        if has(["shower", "bath"]) {
            self = .shower
        } else if has(["car", "drive", "road", "trip"]) {
            self = .drive
        } else if has(["beach", "sea", "ocean", "island", "pool", "summer"]) {
            self = .beach
        } else if has(["club", "party", "dance", "festival", "rave", "stage", "gig", "concert"]) {
            self = .club
        } else if has(["bed", "room", "home", "sofa", "couch"]) {
            self = .bedroom
        } else if has(["city", "roof", "street", "train", "bus", "commute", "night"]) {
            self = .city
        } else if has(["forest", "wood", "cabin", "nature", "mountain", "hike", "camp", "park"]) {
            self = .forest
        } else {
            self = .sky
        }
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

private struct WrappedShowerScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0x0E4A5C), Color(hex: 0x1C7D8F), Color(hex: 0x0A2F3D)], startPoint: .top, endPoint: .bottom)
                Canvas { ctx, size in
                    let tile = size.width / 6
                    var grid = Path()
                    var x: CGFloat = 0
                    while x <= size.width {
                        grid.move(to: CGPoint(x: x, y: 0)); grid.addLine(to: CGPoint(x: x, y: size.height)); x += tile
                    }
                    var y: CGFloat = 0
                    while y <= size.height {
                        grid.move(to: CGPoint(x: 0, y: y)); grid.addLine(to: CGPoint(x: size.width, y: y)); y += tile
                    }
                    ctx.stroke(grid, with: .color(Color.white.opacity(0.12)), lineWidth: 2)
                }
                WrappedMotion { t in
                    Canvas { ctx, size in
                        let head = CGPoint(x: size.width * 0.72, y: size.height * 0.2)
                        for i in 0..<34 {
                            let seed = Double(i) * 7.31
                            let spread = CGFloat(sin(seed)) * size.width * 0.14
                            let p = CGFloat((t * 0.9 + abs(sin(seed * 3.1))).truncatingRemainder(dividingBy: 1))
                            let y = head.y + 20 + p * size.height * 0.85
                            let x = head.x + spread * (0.4 + p)
                            var streak = Path()
                            streak.move(to: CGPoint(x: x, y: y))
                            streak.addLine(to: CGPoint(x: x + spread * 0.02, y: y + 22))
                            ctx.stroke(streak, with: .color(Color(hex: 0xBFEFFF).opacity(0.55 * Double(1 - p * 0.6))), lineWidth: 2)
                        }
                    }
                }
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0xE8F1F5), Color(hex: 0x8FA7B2)], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.32, height: 10)
                    .rotationEffect(.degrees(-28))
                    .position(x: w * 0.86, y: h * 0.13)
                Ellipse()
                    .fill(LinearGradient(colors: [Color(hex: 0xF4FAFC), Color(hex: 0x7C96A3)], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.24, height: w * 0.08)
                    .rotationEffect(.degrees(-14))
                    .position(x: w * 0.72, y: h * 0.19)
                WrappedParticles(count: 14, color: Color.white.opacity(0.5), size: 8...22, speed: 0.05, region: CGRect(x: 0.05, y: 0.4, width: 0.9, height: 0.6))
                ForEach(0..<5, id: \.self) { i in
                    Ellipse()
                        .fill(Color.white.opacity(0.16))
                        .frame(width: w * 0.7, height: h * 0.18)
                        .position(x: w * (0.15 + CGFloat(i) * 0.18), y: h * (0.75 - CGFloat(i % 3) * 0.2))
                        .blur(radius: 40)
                }
            }
        }
    }
}

private struct WrappedDriveScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let horizon = h * 0.56
            ZStack {
                LinearGradient(colors: [Color(hex: 0x14082E), Color(hex: 0x5B1D6B), Color(hex: 0xFF7A59)], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.56))
                Circle()
                    .fill(LinearGradient(colors: [Color(hex: 0xFFE07A), Color(hex: 0xFF5A7A)], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.6, height: w * 0.6)
                    .position(x: w * 0.5, y: horizon - w * 0.06)
                    .mask(alignment: .top) { Rectangle().frame(height: horizon) }
                Path { p in
                    p.move(to: CGPoint(x: 0, y: horizon))
                    p.addLine(to: CGPoint(x: w * 0.18, y: horizon - h * 0.05))
                    p.addLine(to: CGPoint(x: w * 0.36, y: horizon - h * 0.015))
                    p.addLine(to: CGPoint(x: w * 0.62, y: horizon - h * 0.07))
                    p.addLine(to: CGPoint(x: w * 0.84, y: horizon - h * 0.02))
                    p.addLine(to: CGPoint(x: w, y: horizon - h * 0.045))
                    p.addLine(to: CGPoint(x: w, y: h))
                    p.addLine(to: CGPoint(x: 0, y: h))
                    p.closeSubpath()
                }
                .fill(Color(hex: 0x24103A))
                Path { p in
                    p.move(to: CGPoint(x: w * 0.47, y: horizon))
                    p.addLine(to: CGPoint(x: w * 0.53, y: horizon))
                    p.addLine(to: CGPoint(x: w * 1.1, y: h))
                    p.addLine(to: CGPoint(x: -w * 0.1, y: h))
                    p.closeSubpath()
                }
                .fill(LinearGradient(colors: [Color(hex: 0x2E2140), Color(hex: 0x120C1C)], startPoint: .top, endPoint: .bottom))
                WrappedMotion { t in
                    Canvas { ctx, size in
                        for k in 0..<9 {
                            let z = (Double(k) / 9 + t * 0.35).truncatingRemainder(dividingBy: 1)
                            let y0 = horizon + (size.height - horizon) * CGFloat(z * z)
                            let len = CGFloat(8 + 70 * z * z)
                            let width = CGFloat(1.5 + 7 * z)
                            var dash = Path()
                            dash.move(to: CGPoint(x: size.width / 2, y: y0))
                            dash.addLine(to: CGPoint(x: size.width / 2, y: min(size.height, y0 + len)))
                            ctx.stroke(dash, with: .color(Color(hex: 0xFFE07A).opacity(0.9)), lineWidth: width)
                        }
                    }
                }
                WrappedParticles(count: 30, color: Color.white, size: 1.5...3, speed: 0, twinkle: true,
                                 region: CGRect(x: 0, y: 0, width: 1, height: 0.35))
            }
        }
    }
}

private struct WrappedBeachScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0x6CC6FF), Color(hex: 0xFFB3C7), Color(hex: 0xFFD7A0)], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.5))
                Circle()
                    .fill(Color(hex: 0xFFF1A8))
                    .frame(width: w * 0.3, height: w * 0.3)
                    .shadow(color: Color(hex: 0xFFF1A8), radius: 40)
                    .position(x: w * 0.7, y: h * 0.3)
                Rectangle()
                    .fill(LinearGradient(colors: [Color(hex: 0x2EA6D9), Color(hex: 0x1A5F96)], startPoint: .top, endPoint: .bottom))
                    .frame(height: h * 0.3)
                    .position(x: w / 2, y: h * 0.65)
                WrappedMotion { t in
                    Canvas { ctx, size in
                        for k in 0..<5 {
                            let y0 = size.height * (0.53 + CGFloat(k) * 0.045)
                            var wave = Path()
                            for s in 0...40 {
                                let x = size.width * CGFloat(s) / 40
                                let y = y0 + CGFloat(sin(Double(s) * 0.5 + t * 1.4 + Double(k))) * 4
                                if s == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
                            }
                            ctx.stroke(wave, with: .color(Color.white.opacity(0.45 - Double(k) * 0.06)), lineWidth: 2)
                        }
                    }
                }
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h * 0.78))
                    p.addQuadCurve(to: CGPoint(x: w, y: h * 0.74), control: CGPoint(x: w * 0.5, y: h * 0.7))
                    p.addLine(to: CGPoint(x: w, y: h))
                    p.addLine(to: CGPoint(x: 0, y: h))
                    p.closeSubpath()
                }
                .fill(LinearGradient(colors: [Color(hex: 0xF7D9A0), Color(hex: 0xD9A066)], startPoint: .top, endPoint: .bottom))
            }
        }
    }
}

private struct WrappedClubScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0x0A0418), Color(hex: 0x1F0B3A)], startPoint: .top, endPoint: .bottom)
                WrappedMotion { t in
                    Canvas { ctx, size in
                        let top = CGPoint(x: size.width / 2, y: size.height * 0.1)
                        var beams: [(Path, Color)] = []
                        for i in 0..<8 {
                            let a = Double.pi / 2 + sin(t * 0.7 + Double(i) * 0.8) * 0.9
                            var p = Path()
                            p.move(to: top)
                            p.addLine(to: CGPoint(x: top.x + CGFloat(cos(a)) * size.height, y: top.y + CGFloat(sin(a)) * size.height))
                            beams.append((p, WrappedHolo.rainbow[i % WrappedHolo.rainbow.count]))
                        }
                        ctx.drawLayer { layer in
                            layer.addFilter(.blur(radius: 6))
                            for (p, c) in beams { layer.stroke(p, with: .color(c.opacity(0.6)), lineWidth: 8) }
                        }
                        for (p, c) in beams { ctx.stroke(p, with: .color(c), lineWidth: 1.5) }
                    }
                }
                ZStack {
                    Circle().fill(RadialGradient(colors: [Color(hex: 0xF4F4F8), Color(hex: 0x6B6B7A)], center: UnitPoint(x: 0.35, y: 0.3),
                                                 startRadius: 0, endRadius: w * 0.12))
                    Canvas { ctx, size in
                        var grid = Path()
                        for k in 1..<6 {
                            let f = CGFloat(k) / 6
                            grid.move(to: CGPoint(x: 0, y: size.height * f)); grid.addLine(to: CGPoint(x: size.width, y: size.height * f))
                            grid.move(to: CGPoint(x: size.width * f, y: 0)); grid.addLine(to: CGPoint(x: size.width * f, y: size.height))
                        }
                        ctx.stroke(grid, with: .color(Color.black.opacity(0.35)), lineWidth: 1)
                    }
                    .clipShape(Circle())
                }
                .frame(width: w * 0.2, height: w * 0.2)
                .position(x: w / 2, y: h * 0.1)
                WrappedMotion { t in
                    Canvas { ctx, size in
                        for i in 0..<9 {
                            let x = size.width * (CGFloat(i) + 0.5) / 9
                            let bob = CGFloat(abs(sin(t * 3 + Double(i) * 0.9))) * 10
                            let headY = size.height * 0.86 - bob
                            ctx.fill(Path(ellipseIn: CGRect(x: x - 16, y: headY - 16, width: 32, height: 34)), with: .color(Color.black))
                            ctx.fill(Path(roundedRect: CGRect(x: x - 30, y: headY + 14, width: 60, height: size.height), cornerRadius: 24),
                                     with: .color(Color.black))
                        }
                    }
                }
                RadialGradient(colors: [Color(hex: 0xFF4FD8).opacity(0.35), Color.clear], center: .bottom, startRadius: 0, endRadius: h * 0.4)
            }
        }
    }
}

private struct WrappedBedroomScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0x1A1238), Color(hex: 0x2E1F57)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Color(hex: 0xFFB86B).opacity(0.45), Color.clear], center: UnitPoint(x: 0.1, y: 0.62),
                               startRadius: 0, endRadius: w * 0.7)
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: 0x0B1A3A), Color(hex: 0x2A3B72)], startPoint: .top, endPoint: .bottom))
                    Circle().fill(Color(hex: 0xFFF4C2)).frame(width: w * 0.1, height: w * 0.1).offset(x: w * 0.09, y: -h * 0.05)
                    WrappedParticles(count: 14, color: Color.white, size: 1.5...3, speed: 0, twinkle: true)
                    Rectangle().fill(Color(hex: 0x4B3A7A)).frame(width: 6)
                    Rectangle().fill(Color(hex: 0x4B3A7A)).frame(height: 6)
                    RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color(hex: 0x4B3A7A), lineWidth: 8)
                }
                .frame(width: w * 0.46, height: h * 0.28)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .position(x: w * 0.66, y: h * 0.32)
                WrappedMotion { t in
                    Canvas { ctx, size in
                        var wire = Path()
                        wire.move(to: CGPoint(x: -10, y: size.height * 0.12))
                        wire.addQuadCurve(to: CGPoint(x: size.width + 10, y: size.height * 0.1), control: CGPoint(x: size.width * 0.5, y: size.height * 0.24))
                        ctx.stroke(wire, with: .color(Color.white.opacity(0.25)), lineWidth: 1.5)
                        for k in 0..<12 {
                            let f = (CGFloat(k) + 0.5) / 12
                            let x = -10 + (size.width + 20) * f
                            let y = size.height * 0.12 + (size.height * 0.24 - size.height * 0.12) * 2 * f * (1 - f) * 2 - CGFloat(k) * 0.2
                            let a = 0.45 + 0.55 * abs(sin(t * 1.5 + Double(k)))
                            let glow = CGRect(x: x - 9, y: y - 9, width: 18, height: 18)
                            ctx.fill(Path(ellipseIn: glow), with: .color(Color(hex: 0xFFD36E).opacity(0.25 * a)))
                            ctx.fill(Path(ellipseIn: glow.insetBy(dx: 5, dy: 5)), with: .color(Color(hex: 0xFFE9A8).opacity(a)))
                        }
                    }
                }
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Color(hex: 0x3B2A6B))
                    .frame(width: w * 1.1, height: h * 0.3)
                    .position(x: w * 0.5, y: h * 0.92)
                Capsule()
                    .fill(Color(hex: 0xC7B8FF).opacity(0.85))
                    .frame(width: w * 0.36, height: h * 0.07)
                    .position(x: w * 0.28, y: h * 0.78)
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0x7C4DFF), Color(hex: 0x4A2FB0)], startPoint: .top, endPoint: .bottom))
                    .frame(width: w * 0.8, height: h * 0.2)
                    .rotationEffect(.degrees(-3))
                    .position(x: w * 0.66, y: h * 0.88)
            }
        }
    }
}

private struct WrappedCityScene: View {
    private static let towers: [(CGFloat, CGFloat)] = [
        (0.0, 0.42), (0.11, 0.55), (0.2, 0.36), (0.31, 0.62), (0.43, 0.46), (0.52, 0.7), (0.64, 0.4), (0.74, 0.58), (0.86, 0.44), (0.95, 0.52),
    ]

    var body: some View {
        GeometryReader { g in
            ZStack {
                LinearGradient(colors: [Color(hex: 0x0B0F2E), Color(hex: 0x2B1650), Color(hex: 0xFF6F91)], startPoint: .top, endPoint: .bottom)
                Circle().fill(Color(hex: 0xFFF4C2)).frame(width: g.size.width * 0.18, height: g.size.width * 0.18)
                    .shadow(color: Color(hex: 0xFFF4C2).opacity(0.7), radius: 30)
                    .position(x: g.size.width * 0.24, y: g.size.height * 0.2)
                WrappedParticles(count: 26, color: Color.white, size: 1.5...3, speed: 0, twinkle: true,
                                 region: CGRect(x: 0, y: 0, width: 1, height: 0.4))
                WrappedMotion(fps: 4) { t in
                    Canvas { ctx, size in
                        for (i, tw) in WrappedCityScene.towers.enumerated() {
                            let x = size.width * tw.0 - 6
                            let top = size.height * (1 - tw.1 * 0.62)
                            let bw = size.width * 0.13
                            ctx.fill(Path(CGRect(x: x, y: top, width: bw, height: size.height - top)), with: .color(Color(hex: 0x0E0B1F)))
                            var row = 0
                            var y = top + 12
                            while y < size.height - 10 {
                                for col in 0..<3 {
                                    let on = (i * 7 + row * 3 + col * 5 + Int(t / 3) * (i % 2)) % 4 == 0
                                    if on {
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
    }
}

private struct WrappedForestScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0x0B2A2A), Color(hex: 0x1F4F3F), Color(hex: 0xF2C46D)], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.62))
                ridge(w, h, base: 0.55, peaks: [0.0, 0.18, 0.04, 0.22, 0.08, 0.16, 0.0]).fill(Color(hex: 0x2B5A4A))
                ridge(w, h, base: 0.66, peaks: [0.06, 0.0, 0.14, 0.03, 0.12, 0.0, 0.09]).fill(Color(hex: 0x1A3F34))
                Canvas { ctx, size in
                    for i in 0..<11 {
                        let x = size.width * CGFloat(i) / 10
                        let th = size.height * (0.2 + 0.08 * CGFloat((i * 37) % 5) / 4)
                        let base = size.height * 0.9
                        var tree = Path()
                        tree.move(to: CGPoint(x: x, y: base - th))
                        tree.addLine(to: CGPoint(x: x + th * 0.32, y: base))
                        tree.addLine(to: CGPoint(x: x - th * 0.32, y: base))
                        tree.closeSubpath()
                        ctx.fill(tree, with: .color(Color(hex: 0x0D211C)))
                    }
                    ctx.fill(Path(CGRect(x: 0, y: size.height * 0.88, width: size.width, height: size.height * 0.12)), with: .color(Color(hex: 0x0A1A16)))
                }
                WrappedParticles(count: 18, color: Color(hex: 0xC6FF3D), size: 3...6, speed: 0.02, twinkle: true,
                                 region: CGRect(x: 0, y: 0.45, width: 1, height: 0.5))
            }
        }
    }

    private func ridge(_ w: CGFloat, _ h: CGFloat, base: CGFloat, peaks: [CGFloat]) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 0, y: h))
            for (i, k) in peaks.enumerated() {
                p.addLine(to: CGPoint(x: w * CGFloat(i) / CGFloat(peaks.count - 1), y: h * (base - k)))
            }
            p.addLine(to: CGPoint(x: w, y: h))
            p.closeSubpath()
        }
    }
}

private struct WrappedSkyScene: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                LinearGradient(colors: [Color(hex: 0x2B1B5A), Color(hex: 0xFF6B9A), Color(hex: 0xFFC46B)], startPoint: .top, endPoint: .bottom)
                Circle()
                    .fill(Color(hex: 0xFFF1A8))
                    .frame(width: w * 0.5, height: w * 0.5)
                    .shadow(color: Color(hex: 0xFFE07A), radius: 50)
                    .position(x: w * 0.5, y: h * 0.62)
                WrappedMotion(fps: 20) { t in
                    ZStack {
                        ForEach(0..<6, id: \.self) { i in
                            let x = (CGFloat(i) * 0.23 + CGFloat(t * 0.01)).truncatingRemainder(dividingBy: 1.4) - 0.2
                            Ellipse()
                                .fill(Color.white.opacity(0.35))
                                .frame(width: w * 0.6, height: h * 0.07)
                                .position(x: w * x, y: h * (0.2 + CGFloat(i % 3) * 0.12))
                                .blur(radius: 16)
                        }
                    }
                }
            }
        }
    }
}
