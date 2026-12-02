import SwiftUI

/// The portal: a ring of light that tears open, swirling with sparks and arcs. Drawn natively (additive glow and
/// particles a Lottie file can't do well), timed off one clock so the ring and the aperture behind it stay locked.

enum CometPortalPalette {
    /// Comet website colours are pending confirmation; change them here. Hot core first.
    static let hex: [UInt32] = [0xFFFFFFFF, 0x8BF3FFFF, 0x4F7DFFFF, 0xB36BFFFF, 0xFF5FD2FF]
    static var colors: [Color] { hex.map { Color(rgba: $0) } }
}

struct PortalRim: View {
    /// Ring radius in points.
    var radius: CGFloat
    var center: CGPoint
    /// Seconds, for the swirl.
    var time: Double
    var intensity: Double = 1
    var particles = 150

    var body: some View {
        Canvas { ctx, size in
            guard radius > 1, intensity > 0.01 else { return }
            let colors = CometPortalPalette.colors
            ctx.blendMode = .plusLighter

            // Bloom: wide soft passes down to a hot core line.
            let passes: [(CGFloat, Double, Int)] = [(radius * 0.34 + 30, 0.10, 3), (radius * 0.16 + 16, 0.22, 2), (radius * 0.06 + 7, 0.5, 1), (2.5, 1, 0)]
            for (width, alpha, colour) in passes {
                ctx.stroke(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                           with: .color(colors[colour].opacity(alpha * intensity)), lineWidth: width)
            }

            // Sparks: short tangential streaks orbiting the ring at different speeds.
            var rng = SplitMix(seed: 11)
            for _ in 0..<particles {
                let base = rng.next(0, 2 * .pi)
                let speed = rng.next(1.2, 4.2) * (rng.next(0, 1) > 0.15 ? 1 : -1)
                let a = base + time * speed
                let r = radius * (1 + rng.next(-0.1, 0.16))
                let len = rng.next(0.05, 0.22)
                var p = Path()
                p.addArc(center: center, radius: r, startAngle: .radians(a), endAngle: .radians(a + len * (speed > 0 ? 1 : -1)), clockwise: speed < 0)
                let c = colors[Int(rng.next(0, Double(colors.count) - 0.01))]
                ctx.stroke(p, with: .color(c.opacity(rng.next(0.35, 0.95) * intensity)), style: StrokeStyle(lineWidth: rng.next(1, 3.2), lineCap: .round))
            }

            // Arcs: jagged lightning crawling round the rim, re-struck every 70 ms.
            var bolt = SplitMix(seed: UInt64(time * 14))
            for _ in 0..<7 {
                let start = bolt.next(0, 2 * .pi), span = bolt.next(0.25, 0.7)
                var p = Path()
                let steps = 9
                for s in 0...steps {
                    let a = start + span * Double(s) / Double(steps)
                    let r = radius * (1 + bolt.next(-0.07, 0.07))
                    let pt = CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r)
                    s == 0 ? p.move(to: pt) : p.addLine(to: pt)
                }
                ctx.stroke(p, with: .color(colors[1].opacity(0.85 * intensity)), lineWidth: 1.4)
                ctx.stroke(p, with: .color(colors[2].opacity(0.35 * intensity)), lineWidth: 6)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The opening: from a spark at `origin` the ring rushes outward past the screen edge, the landing showing through
/// its aperture. 1.25 s, then it's gone and the landing is fully interactive.
struct PortalOpening {
    static let duration = 1.25

    /// Ring radius at `t` seconds for a screen of `size`, opening from `origin`.
    static func radius(at t: Double, origin: CGPoint, size: CGSize) -> CGFloat {
        let reach = [CGPoint.zero, CGPoint(x: size.width, y: 0), CGPoint(x: 0, y: size.height), CGPoint(x: size.width, y: size.height)]
            .map { hypot($0.x - origin.x, $0.y - origin.y) }.max() ?? 1000
        let p = min(1, max(0, t / duration))
        // Ignite (a small, fizzing ring), hold a beat, then rush out.
        if p < 0.3 {
            let k = p / 0.3
            return 64 * (1 - pow(1 - k, 3))
        }
        let k = (p - 0.3) / 0.7
        return 64 + (reach * 1.15 - 64) * pow(k, 2.2)
    }

    static func intensity(at t: Double) -> Double {
        let p = t / duration
        return p < 0.85 ? 1 : max(0, 1 - (p - 0.85) / 0.15)
    }
}
