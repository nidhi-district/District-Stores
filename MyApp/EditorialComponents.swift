import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive

// MARK: - Imagery

/// Fills its proposed frame with the asset named by `art.image`, or a generative placeholder.
/// Decorative by default; the enclosing element supplies the accessibility label.
struct ArtView: View {
    let art: Art
    /// Vertical scroll parallax as a fraction of the frame height (0 = none). The image moves slower
    /// than its frame as the page scrolls, and is overscanned so edges never show.
    var parallax: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let amount = reduceMotion ? 0 : parallax
        Color.clear
            .overlay {
                image
                    .scaleEffect(1 + amount * 2)
                    .visualEffect { content, proxy in
                        guard amount > 0, let page = proxy.bounds(of: .scrollView(axis: .vertical)) else { return content.offset(y: 0) }
                        let midY = proxy.frame(in: .scrollView(axis: .vertical)).midY
                        let travel = max(-1, min(1, (midY - page.height / 2) / page.height))
                        return content.offset(y: -travel * amount * proxy.size.height)
                    }
            }
            .clipped()
            .accessibilityHidden(true)
    }

    @ViewBuilder private var image: some View {
        if let name = art.image, Self.assetExists(name) {
            Image(name).resizable().scaledToFill()
        } else {
            GenerativeArt(art: art)
        }
    }

    static func assetExists(_ name: String) -> Bool {
        #if canImport(UIKit)
        UIImage(named: name) != nil
        #else
        NSImage(named: name) != nil
        #endif
    }
}

/// Bottom-weighted legibility scrim for fixed-white text over photography.
struct ImageScrim: View {
    var strength: Double = 0.85

    var body: some View {
        LinearGradient(
            colors: [M.proposedOverlayScrim.opacity(0), M.proposedOverlayScrim.opacity(strength)],
            startPoint: .center,
            endPoint: .bottom
        )
        .allowsHitTesting(false)
    }
}

/// Placeholder used only when a photo asset is missing. Colours come from content data, not UI tokens.
struct GenerativeArt: View {
    let art: Art

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let j = art.jitter

            ZStack {
                LinearGradient(colors: art.colors, startPoint: .top, endPoint: .bottom)
                Image(systemName: art.symbol)
                    .resizable()
                    .scaledToFit()
                    .frame(height: h * 0.74)
                    .foregroundStyle(.black.opacity(0.3))
                    .offset(x: j * w * 0.35, y: h * 0.16)
            }
            .frame(width: w, height: h)
        }
    }
}

// MARK: - Headers & labels

/// One corner radius for every card and photo frame in the Editorial tab.
enum EditorialCard {
    static let radius = BackstageTokens.Responsive.cornerRadiusCorner12
    static let shape = RoundedRectangle(cornerRadius: radius)
}

/// Section opener: a numbered hairline rule, then a tight, lowercase display headline.
struct SectionHeader: View {
    let number: Int
    let lines: [String]
    @Environment(\.editorialStyle) private var style

    var body: some View {
        if style == .newspaper {
            NewspaperSectionHeader(number: number, title: lines.joined(separator: " "))
        } else {
            magazine
        }
    }

    private var magazine: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace12) {
            HStack(spacing: R.spacingSpace8) {
                Text(String(format: "%02d", number))
                    .backstageText(.specialTitle)
                    .foregroundStyle(M.textTertiary)
                Rectangle().fill(M.borderSubtle).frame(height: R.stroke1Px)
                // A printer's ornament closes the rule; an arrow here read as a tappable link.
                Image(systemName: "sparkle")
                    .font(.system(size: 9, weight: .regular))
                    .foregroundStyle(M.iconTertiary)
            }
            .accessibilityHidden(true)

            EditorialHeadline(lines: lines, size: DisplaySize.section, kinetic: true)
                .foregroundStyle(M.textPrimary)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, R.spacingSpace16)
    }
}

// MARK: - Newspaper style (District Vogue)

/// Which typographic voice the shared sections speak in. District Stores uses the magazine voice;
/// District Vogue's newspaper edition switches the section openers to newsprint headlines.
enum EditorialStyle { case magazine, newspaper }

private struct EditorialStyleKey: EnvironmentKey {
    static let defaultValue = EditorialStyle.magazine
}

extension EnvironmentValues {
    var editorialStyle: EditorialStyle {
        get { self[EditorialStyleKey.self] }
        set { self[EditorialStyleKey.self] = newValue }
    }
}

/// Newsprint type: Playfair Display for headlines and the nameplate, a condensed face (Anton) for
/// folios, datelines and kickers. (Running text uses Source Serif via the Vogue text styles.)
enum NewsType {
    static func serif(_ size: CGFloat, _ weight: Weight = .bold) -> Font {
        .custom(weight.face, size: size, relativeTo: .title)
    }

    static func condensed(_ size: CGFloat) -> Font {
        .custom("Anton-Regular", size: size, relativeTo: .caption)
    }

    enum Weight {
        case regular, semibold, bold, black, italic

        var face: String {
            switch self {
            case .regular: "PlayfairDisplay-Regular"
            case .semibold: "PlayfairDisplayRoman-SemiBold"
            case .bold: "PlayfairDisplayRoman-Bold"
            case .black: "PlayfairDisplayRoman-Black"
            case .italic: "PlayfairDisplay-Italic"
            }
        }
    }
}

private struct NewspaperPageKey: EnvironmentKey {
    static let defaultValue: Int? = nil
}

extension EnvironmentValues {
    /// The printed page a section sits on in the newspaper edition, for its folio.
    var newspaperPage: Int? {
        get { self[NewspaperPageKey.self] }
        set { self[NewspaperPageKey.self] = newValue }
    }
}

/// A section opener set like a newspaper page: folio and section kicker between rules, the
/// headline in Playfair, an italic deck (standfirst) under it, and the desk's byline.
struct NewspaperSectionHeader: View {
    let number: Int
    let title: String
    @Environment(\.newspaperPage) private var printedPage

    private var headline: String { title.prefix(1).uppercased() + title.dropFirst() }
    private var copy: NewsCopy.Entry? { NewsCopy.entries[headline] }

    var body: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace12) {
            HStack(spacing: R.spacingSpace8) {
                Text("PAGE \(String(format: "%02d", printedPage ?? number))")
                Rectangle().fill(M.borderModerate).frame(height: R.stroke1Px)
                if let kicker = copy?.kicker { Text(kicker) }
            }
            .font(NewsType.condensed(12))
            .tracking(1.6)
            .foregroundStyle(M.textSecondary)
            .accessibilityHidden(true)

            Text(headline)
                .font(NewsType.serif(34, .bold))
                .foregroundStyle(M.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            if let deck = copy?.deck {
                Text(deck)
                    .font(.custom("SourceSerif4Italic-Italic", size: 17, relativeTo: .body))
                    .foregroundStyle(M.textSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: R.spacingSpace8) {
                    Rectangle().fill(M.textSecondary).frame(width: 18, height: R.stroke1Px)
                    Text("WORDS — THE DISTRICT STYLE DESK")
                        .font(NewsType.condensed(10.5))
                        .tracking(1.4)
                        .foregroundStyle(M.textTertiary)
                }
                .accessibilityHidden(true)
            }

            Rectangle().fill(M.borderModerate).frame(height: R.stroke1Px)
                .padding(.top, R.spacingSpace4)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, R.spacingSpace16)
    }
}

/// Newspaper copy for each page: a section kicker and the deck under the headline. It describes
/// what is on the page and makes no claims about brands.
enum NewsCopy {
    struct Entry {
        let kicker: String
        let deck: String
    }

    static let entries: [String: Entry] = [
        "Homegrown & unfiltered": Entry(kicker: "CULTURE",
            deck: "Six homegrown labels, the hands behind them, and the shops in your district where you can see the work up close."),
        "Hot off the rack": Entry(kicker: "NEW IN",
            deck: "This week leans warm: golds, cocoa browns and washed denim that already looks lived in. Every piece is on a shelf near you."),
        "What goes well with?": Entry(kicker: "STYLE",
            deck: "One staple, many lives. The quiet basics that let the loud pieces work, styled every way we could think of."),
        "The quote": Entry(kicker: "OPINION",
            deck: "Overheard at the style desk, and true more often than not."),
        "Cop these looks": Entry(kicker: "THE EDIT",
            deck: "Our favourite looks of the week, taken apart piece by piece so you can find each one in a store nearby."),
        "Fits for every plan": Entry(kicker: "OCCASIONS",
            deck: "Plans set the dress code. A wardrobe for everything on your calendar, from Diwali parties to Sunday brunch."),
        "Pick your palette": Entry(kicker: "COLOUR",
            deck: "Colour is the fastest way to change a mood. Choose a palette and see the looks that wear it best."),
        "In this issue": Entry(kicker: "CONTENTS",
            deck: "Everything in this edition, page by page."),
    ]
}

/// Hairline rule with a centred ornament, used to frame interludes.
struct OrnamentRule: View {
    var body: some View {
        HStack(spacing: R.spacingSpace12) {
            Rectangle().fill(M.borderSubtle).frame(height: R.stroke1Px)
            Image(systemName: "sparkle")
                .font(.system(size: 10, weight: .regular))
                .foregroundStyle(M.iconTertiary)
            Rectangle().fill(M.borderSubtle).frame(height: R.stroke1Px)
        }
        .accessibilityHidden(true)
    }
}

/// Printer's crop marks just outside each corner of the view.
struct CropMarks: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            let gap: CGFloat = 4, len: CGFloat = 10
            Path { p in
                for (x, y, sx, sy) in [(0.0, 0.0, -1.0, -1.0), (w, 0.0, 1.0, -1.0), (0.0, h, -1.0, 1.0), (w, h, 1.0, 1.0)] {
                    p.move(to: CGPoint(x: x + sx * gap, y: y))
                    p.addLine(to: CGPoint(x: x + sx * (gap + len), y: y))
                    p.move(to: CGPoint(x: x, y: y + sy * gap))
                    p.addLine(to: CGPoint(x: x, y: y + sy * (gap + len)))
                }
            }
            .stroke(M.borderIntense, lineWidth: R.stroke1Px)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    func cropMarks() -> some View { overlay { CropMarks() } }
}

/// Dotted leader line, as in a table of contents.
struct DottedLeader: View {
    var body: some View {
        LeaderLine()
            .stroke(M.borderModerate, style: StrokeStyle(lineWidth: R.stroke1Px, lineCap: .round, dash: [1, 5]))
            .frame(height: R.stroke1Px)
            .accessibilityHidden(true)
    }

    private struct LeaderLine: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: r.minX, y: r.midY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
            return p
        }
    }
}

/// Solid circular arrow affordance (visual only; the enclosing element is the control).
struct CircleArrow: View {
    var systemName = "chevron.right"
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.32, weight: .bold))
            .foregroundStyle(M.buttonPrimaryIcon)
            .frame(width: size, height: size)
            .background(M.buttonPrimaryBackground, in: Circle())
            .accessibilityHidden(true)
    }
}

/// Donut of palette segments. Swatch colours are content data.
struct PaletteWheel: View {
    let hexes: [UInt32]
    var lineWidth: CGFloat = 16

    var body: some View {
        let n = CGFloat(hexes.count)
        ZStack {
            ForEach(hexes.indices, id: \.self) { i in
                Circle()
                    .trim(from: CGFloat(i) / n, to: CGFloat(i + 1) / n)
                    .stroke(Color(hex: hexes[i]), style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
            }
        }
        .rotationEffect(.degrees(-90))
        .padding(lineWidth / 2)
        .accessibilityHidden(true)
    }
}

/// A palette as overlapping swatch chips on a glass pill, like fabric cuttings fanned out.
struct PaletteSwatches: View {
    let hexes: [UInt32]
    var size: CGFloat = 34

    var body: some View {
        HStack(spacing: -size * 0.3) {
            ForEach(hexes.indices, id: \.self) { i in
                Circle()
                    .fill(Color(hex: hexes[i]))
                    // A soft top-left sheen so each chip reads as a material, not a flat dot.
                    .overlay(Circle().fill(LinearGradient(colors: [M.iconWhite.opacity(0.25), .clear],
                                                          startPoint: .topLeading, endPoint: .center)))
                    .overlay(Circle().strokeBorder(M.iconWhite, lineWidth: 2))
                    .frame(width: size, height: size)
                    .shadow(color: M.effectsShadowM, radius: 3, x: -1, y: 1)
                    .zIndex(Double(-i))
            }
        }
        .padding(R.spacingSpace4 + 2)
        .liquidGlass(in: Capsule(), clear: true)
        .elevation(.floating)
        .accessibilityHidden(true)
    }
}

/// Square brand logo tile placed on photography: the brand's logo picture when it is bundled
/// (Assets › Logos › logo_<brand>), otherwise its text mark.
struct BrandMark: View {
    let brand: String
    let mark: String
    var size: CGFloat = 40

    /// Logos that are already square app-icon artwork and fill the tile edge to edge.
    private static let fullBleed: Set<String> = ["logo_bonkers_corner", "logo_snitch", "logo_the_souled_store",
                                                 // Stores home, cut from the app's own tiles.
                                                 "logo_anta", "logo_joyalukkas", "logo_shoppers_stop", "logo_pantaloons",
                                                 "logo_limited_edt", "logo_reliance_trends", "logo_united_colors_of_benetton",
                                                 "logo_puma"]
    /// White logos that need a dark tile.
    private static let onDark: Set<String> = ["logo_nicobar"]

    private var asset: String {
        "logo_" + brand.lowercased()
            .replacingOccurrences(of: "&", with: "")
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .joined(separator: "_")
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: R.cornerRadiusCorner8)
        Group {
            if ArtView.assetExists(asset) {
                if Self.fullBleed.contains(asset) {
                    Image(asset).resizable().scaledToFill()
                } else {
                    Image(asset).resizable().scaledToFit()
                        .padding(size * 0.16)
                }
            } else {
                Text(mark)
                    .backstageText(.label3)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    // Fit the square, but never below 10pt (label 3 is 12pt).
                    .minimumScaleFactor(10 / 12)
                    .foregroundStyle(M.textInverse)
                    .padding(R.spacingSpace4)
            }
        }
        .frame(width: size, height: size)
        .background(Self.onDark.contains(asset) && ArtView.assetExists(asset) ? M.textBlack : M.surfaceInverse)
        .clipShape(shape)
        .accessibilityHidden(true)
    }
}

// MARK: - Floating controls

struct GlassIconButton: View {
    let systemName: String
    let label: String
    /// The visible circle. Smaller sizes keep a 44pt tap target.
    var size: CGFloat = 44
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(M.iconPrimary)
                .frame(width: size, height: size)
                .contentShape(Circle())
                .liquidGlass(in: Circle(), interactive: true, clear: true)
                .frame(width: max(size, 44), height: max(size, 44))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Endless horizontally scrolling content; static when Reduce Motion is on.
struct Marquee<Content: View>: View {
    var speed: Double = 36
    /// Scrolls left to right instead of right to left.
    var reversed = false
    @ViewBuilder let content: () -> Content
    @State private var width: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let travel = width > 0 && !reduceMotion ? CGFloat((t * speed).truncatingRemainder(dividingBy: Double(width))) : 0
            HStack(spacing: 0) {
                content().fixedSize().background(
                    GeometryReader { g in Color.clear.onAppear { width = g.size.width } }
                )
                content().fixedSize()
                content().fixedSize()
            }
            .offset(x: reversed ? travel - width : -travel)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Shop-the-look

struct HotspotPin: View {
    let spot: Hotspot
    let isActive: Bool
    /// A plain white dot instead of the glass tag.
    var dot = false
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            ZStack {
                if !reduceMotion && !isActive {
                    // The dot's pulse is smaller and shorter-reaching than the tag's.
                    Circle()
                        .stroke(M.iconWhite, lineWidth: R.stroke1Px)
                        .frame(width: dot ? 18 : 28, height: dot ? 18 : 28)
                        .phaseAnimator([false, true]) { ring, expanded in
                            ring.scaleEffect(expanded ? (dot ? 1.5 : 1.8) : 1).opacity(expanded ? 0 : 1)
                        } animation: { expanded in
                            expanded ? .easeOut(duration: 1.6) : .linear(duration: 0)
                        }
                }
                if dot {
                    Circle()
                        .fill(M.iconWhite)
                        .frame(width: 8, height: 8)
                        .overlay { Circle().strokeBorder(.black.opacity(0.15), lineWidth: R.stroke1Px) }
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        .padding(5)
                        .background(Circle().fill(M.iconWhite.opacity(0.25)))
                } else {
                    Color.clear
                        .frame(width: 28, height: 28)
                        .liquidGlass(in: Circle(), interactive: true)
                    // A shopping tag: the pin opens the piece and similar options.
                    Image(systemName: "tag.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(M.iconPrimary)
                }
            }
            .frame(width: 44, height: 44)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spot.item)
        .accessibilityValue(spot.price)
        .accessibilityHint("Shows ways to buy this piece")
    }
}

// MARK: - Dominant colour

/// Extracts a vivid dominant colour from a photo for ambient glows. Results are cached per asset.
/// The colour is derived from content imagery, not a UI token.
@MainActor
enum DominantColor {
    private static var cache: [String: Color] = [:]

    static func of(_ art: Art) -> Color {
        let key = art.image ?? "seed-\(art.seed)"
        if let hit = cache[key] { return hit }
        let colour = art.image.flatMap(extract) ?? art.colors.dropFirst().first ?? art.colors[0]
        cache[key] = colour
        return colour
    }

    private static var footCache: [String: Color] = [:]
    private static var headCache: [String: Color] = [:]

    /// The photo's own colour across its top third, deepened the same way, for washes that
    /// carry text at the top of a card.
    static func head(of art: Art) -> Color {
        let key = art.image ?? "seed-\(art.seed)"
        if let hit = headCache[key] { return hit }
        let colour = art.image.flatMap { averageRegion($0, top: true) } ?? art.colors[0]
        headCache[key] = colour
        return colour
    }

    /// The photo's own colour where a caption sits: the average of its lower third, deepened a
    /// little so white text stays legible on a scrim washed with it.
    static func foot(of art: Art) -> Color {
        let key = art.image ?? "seed-\(art.seed)"
        if let hit = footCache[key] { return hit }
        let colour = art.image.flatMap { averageRegion($0, top: false) } ?? art.colors.last ?? art.colors[0]
        footCache[key] = colour
        return colour
    }

    /// Average colour of the image's top or bottom third.
    private static func averageRegion(_ name: String, top: Bool) -> Color? {
        guard let image = cgImage(named: name) else { return nil }
        let side = 24
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let ctx = CGContext(
            data: &pixels, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.interpolationQuality = .medium
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))

        // Rows run top to bottom in the buffer.
        var r = 0.0, g = 0.0, b = 0.0, n = 0.0
        for row in (top ? 0..<(side / 3) : (side * 2 / 3)..<side) {
            for col in 0..<side {
                let i = (row * side + col) * 4
                r += Double(pixels[i]); g += Double(pixels[i + 1]); b += Double(pixels[i + 2]); n += 1
            }
        }
        let (h, s, v) = hsv(r / n / 255, g / n / 255, b / n / 255)
        return Color(hue: h, saturation: min(0.9, s * 1.15), brightness: min(0.62, max(0.22, v * 0.85)))
    }

    private static func extract(_ name: String) -> Color? {
        guard let image = cgImage(named: name) else { return nil }
        let side = 32
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let ctx = CGContext(
            data: &pixels, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.interpolationQuality = .medium
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))

        // Hue histogram weighted by saturation × brightness, ignoring near-greys and shadows.
        let bins = 12
        var weight = [Double](repeating: 0, count: bins)
        var sums = [(h: Double, s: Double, v: Double)](repeating: (0, 0, 0), count: bins)
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let (h, s, v) = hsv(Double(pixels[i]) / 255, Double(pixels[i + 1]) / 255, Double(pixels[i + 2]) / 255)
            guard s > 0.18, v > 0.2 else { continue }
            let w = s * v
            let b = min(bins - 1, Int(h * Double(bins)))
            weight[b] += w
            sums[b].h += h * w; sums[b].s += s * w; sums[b].v += v * w
        }
        guard let best = weight.indices.max(by: { weight[$0] < weight[$1] }), weight[best] > 0 else {
            return Color(hue: 0, saturation: 0, brightness: 0.55)
        }
        let w = weight[best]
        return Color(hue: sums[best].h / w, saturation: max(0.5, min(0.85, sums[best].s / w * 1.2)), brightness: 0.8)
    }

    private static func hsv(_ r: Double, _ g: Double, _ b: Double) -> (Double, Double, Double) {
        let maxC = max(r, g, b), minC = min(r, g, b), delta = maxC - minC
        var h = 0.0
        if delta > 0 {
            if maxC == r { h = ((g - b) / delta).truncatingRemainder(dividingBy: 6) }
            else if maxC == g { h = (b - r) / delta + 2 }
            else { h = (r - g) / delta + 4 }
            h /= 6
            if h < 0 { h += 1 }
        }
        return (h, maxC == 0 ? 0 : delta / maxC, maxC)
    }

    private static func cgImage(named name: String) -> CGImage? {
        #if canImport(UIKit)
        UIImage(named: name)?.cgImage
        #else
        NSImage(named: name)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
        #endif
    }
}
