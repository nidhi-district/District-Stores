import SwiftUI

/// The Secret Drop's visual language: a comic-print "multiverse issue". Each section lives in one box's colour world,
/// with halftone, speed lines, starbursts and inked panels drawn here in code. Everything is generic print craft:
/// no characters, logos or symbols are drawn. The only branded imagery is the supplied box photography.

// MARK: - Colour worlds

struct CometWorld: Equatable {
    /// Deep field colour (backgrounds).
    let deep: Color
    /// Main colour (panels, floods).
    let base: Color
    /// Hot accent (glows, numerals, highlights).
    let hot: Color
    /// Text on `base`: white, or ink where the colour is too light for white (checked to WCAG AA).
    let onBase: Color

    static let ink = Color(rgba: 0x0B0710FF)
    static let paper = Color(rgba: 0xFFF3DCFF)

    /// Each box's world, from its print colour.
    static func of(_ edition: String) -> CometWorld {
        switch edition {
        case "doom": .doom
        case "blackpanther": .panther
        case "loki": .loki
        case "thor": .thor
        case "magneto": .magneto
        case "fantasticfour": .four
        default: .multiverse
        }
    }

    static let doom = CometWorld(deep: Color(rgba: 0x03190CFF), base: Color(rgba: 0x0D6B33FF), hot: Color(rgba: 0x4CF08EFF), onBase: .white)
    static let panther = CometWorld(deep: Color(rgba: 0x07082BFF), base: Color(rgba: 0x26239AFF), hot: Color(rgba: 0x8E85FFFF), onBase: .white)
    static let loki = CometWorld(deep: Color(rgba: 0x3A1A02FF), base: Color(rgba: 0xF3920FFF), hot: Color(rgba: 0xFFD447FF), onBase: ink)
    static let thor = CometWorld(deep: Color(rgba: 0x2A0406FF), base: Color(rgba: 0xC81E26FF), hot: Color(rgba: 0xFF6B5AFF), onBase: .white)
    static let magneto = CometWorld(deep: Color(rgba: 0x170732FF), base: Color(rgba: 0x5A27A8FF), hot: Color(rgba: 0xC08CFFFF), onBase: .white)
    static let four = CometWorld(deep: Color(rgba: 0x04183AFF), base: Color(rgba: 0x0F5FB5FF), hot: Color(rgba: 0x6CC6FFFF), onBase: .white)
    static let multiverse = CometWorld(deep: Color(rgba: 0x0B0716FF), base: Color(rgba: 0x241445FF), hot: Color(rgba: 0x8BF3FFFF), onBase: .white)
}

// MARK: - Type

enum ComicFont {
    /// Condensed display caps for headlines and numerals.
    static func display(_ size: CGFloat) -> Font { .custom("Anton-Regular", size: size, relativeTo: .largeTitle) }
    static func caption(_ size: CGFloat = 12) -> Font { .custom("BeVietnamPro-Bold", size: size, relativeTo: .caption) }
}

extension View {
    /// Inked comic lettering: a hard outline and a solid drop in a world colour.
    func comicInk(drop: Color = CometWorld.ink, depth: CGFloat = 4, outline: CGFloat = 1.5) -> some View {
        self
            .shadow(color: CometWorld.ink, radius: 0, x: outline, y: outline)
            .shadow(color: CometWorld.ink, radius: 0, x: -outline, y: -outline)
            .shadow(color: CometWorld.ink, radius: 0, x: outline, y: -outline)
            .shadow(color: CometWorld.ink, radius: 0, x: -outline, y: outline)
            .shadow(color: drop, radius: 0, x: depth, y: depth)
    }
}

/// A headline in comic caps, with an optional kicker above it in a paper tag.
struct ComicHeadline: View {
    let text: String
    var kicker: String? = nil
    var size: CGFloat = 40
    var world: CometWorld = .multiverse
    var color: Color = .white

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let kicker {
                Text(kicker.uppercased())
                    .font(ComicFont.caption(11))
                    .tracking(1.6)
                    .foregroundStyle(CometWorld.ink)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(world.hot, in: Rectangle())
                    .rotationEffect(.degrees(-2))
            }
            Text(text.uppercased())
                .font(ComicFont.display(size))
                .lineSpacing(-size * 0.12)
                .foregroundStyle(color)
                .comicInk(drop: world.deep, depth: size * 0.09)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
    }
}

// MARK: - Print craft

/// Ben-Day dots fading across the frame.
struct Halftone: View {
    var color: Color = .white
    var spacing: CGFloat = 9
    var maxDot: CGFloat = 3.2
    /// Where the dots are biggest (they fall off with distance).
    var focus: UnitPoint = .topTrailing
    var opacity: Double = 0.16

    var body: some View {
        Canvas { ctx, size in
            let fx = focus.x * size.width, fy = focus.y * size.height
            let reach = hypot(size.width, size.height)
            var y: CGFloat = 0, row = 0
            while y < size.height + spacing {
                var x: CGFloat = row % 2 == 0 ? 0 : spacing / 2
                while x < size.width + spacing {
                    let d = hypot(x - fx, y - fy) / reach
                    let r = maxDot * max(0, 1 - d * 1.35)
                    if r > 0.35 { ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(color)) }
                    x += spacing
                }
                y += spacing * 0.866
                row += 1
            }
        }
        .opacity(opacity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Radial action lines bursting from a point.
struct SpeedLines: View {
    var color: Color = .white
    var center: UnitPoint = .center
    var count = 64
    var opacity: Double = 0.12
    var seed: UInt64 = 7

    var body: some View {
        Canvas { ctx, size in
            var rng = SplitMix(seed: seed)
            let c = CGPoint(x: center.x * size.width, y: center.y * size.height)
            let reach = hypot(size.width, size.height)
            for i in 0..<count {
                let a = Double(i) / Double(count) * 2 * .pi + rng.next(-0.03, 0.03)
                let inner = reach * rng.next(0.18, 0.42)
                let spread = rng.next(0.004, 0.016)
                var p = Path()
                p.move(to: CGPoint(x: c.x + cos(a - spread) * inner, y: c.y + sin(a - spread) * inner))
                p.addLine(to: CGPoint(x: c.x + cos(a) * reach, y: c.y + sin(a) * reach))
                p.addLine(to: CGPoint(x: c.x + cos(a + spread) * inner, y: c.y + sin(a + spread) * inner))
                p.closeSubpath()
                ctx.fill(p, with: .color(color))
            }
        }
        .opacity(opacity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A jagged comic starburst.
struct Starburst: Shape {
    var points = 14
    var depth: CGFloat = 0.28

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY), r = min(rect.width, rect.height) / 2
        var p = Path()
        for i in 0..<(points * 2) {
            let a = Double(i) / Double(points * 2) * 2 * .pi - .pi / 2
            let rr = i % 2 == 0 ? r : r * (1 - depth) * (i % 4 == 1 ? 1.0 : 0.92)
            let pt = CGPoint(x: c.x + cos(a) * rr, y: c.y + sin(a) * rr)
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        p.closeSubpath()
        return p
    }
}

/// A slanted band edge between two sections.
struct SlantEdge: Shape {
    /// Rise across the width, as a fraction of height (positive: higher on the right).
    var rise: CGFloat = 1

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rise > 0 ? rect.maxY : rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rise > 0 ? rect.minY : rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// An inked panel: thick border and a hard offset shadow.
struct ComicPanel: ViewModifier {
    var fill: Color
    var shadow: Color = CometWorld.ink
    var radius: CGFloat = 14
    var tilt: Double = 0
    var border: CGFloat = 2.5

    func body(content: Content) -> some View {
        content
            .background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(CometWorld.ink, lineWidth: border))
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(shadow).offset(x: 5, y: 5))
            .rotationEffect(.degrees(tilt))
    }
}

extension View {
    func comicPanel(_ fill: Color, shadow: Color = CometWorld.ink, radius: CGFloat = 14, tilt: Double = 0, border: CGFloat = 2.5) -> some View {
        modifier(ComicPanel(fill: fill, shadow: shadow, radius: radius, tilt: tilt, border: border))
    }
}

/// A full-bleed section in one colour world: deep-to-base flood, a burst of speed lines and halftone.
struct WorldBackdrop: View {
    let world: CometWorld
    var burst: UnitPoint = .topTrailing
    var seed: UInt64 = 3

    var body: some View {
        ZStack {
            LinearGradient(colors: [world.base, world.deep], startPoint: .topTrailing, endPoint: .bottomLeading)
            RadialGradient(colors: [world.hot.opacity(0.45), .clear], center: burst, startRadius: 0, endRadius: 420)
            SpeedLines(color: .white, center: burst, count: 72, opacity: 0.08, seed: seed)
            Halftone(color: .black, spacing: 8, maxDot: 3, focus: UnitPoint(x: 1 - burst.x, y: 1 - burst.y), opacity: 0.22)
        }
        .accessibilityHidden(true)
    }
}

/// A box photograph cut out of its backdrop (`comet_box_<edition>`), with a contact shadow.
struct BoxCutout: View {
    let edition: String
    var width: CGFloat
    var tilt: Double = 0
    var silhouette = false
    var glow: Color = .clear

    var body: some View {
        CometImage(name: "comet_box_\(edition)", maxPixel: max(300, width * 3))
            .aspectRatio(0.672, contentMode: .fit)
            .frame(width: width)
            .colorMultiply(silhouette ? .black : .white)
            .shadow(color: glow, radius: silhouette ? 18 : 24)
            .shadow(color: .black.opacity(0.55), radius: 14, x: 6, y: 14)
            .rotationEffect(.degrees(tilt))
            .accessibilityHidden(true)
    }
}

// MARK: - Deterministic randomness (stable art between renders)

struct SplitMix {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func next(_ lo: Double, _ hi: Double) -> Double { lo + Double(next() % 1_000_000) / 1_000_000 * (hi - lo) }
}
