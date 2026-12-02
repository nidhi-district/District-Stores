import SwiftUI

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive
private typealias C = POPColor

/// POP's own visual idea: the 5+1 dial. Six arcs ring the Palmonas ring; five light up one by one as the months you pay,
/// and the sixth glows gold as the month Palmonas adds. Used on the Stores banner.

// MARK: - Type

enum POPType {
    /// The editorial serif for headlines (Playfair Display).
    static func serif(_ size: CGFloat) -> Font { .custom("Figtree-Light", size: size) }

    /// Small tracked caps, for eyebrows.
    static func eyebrow(_ text: String, size: CGFloat = 11, color: Color = POPColor.blush) -> some View {
        Text(text.uppercased())
            .font(.custom("BeVietnamPro-SemiBold", size: size))
            .tracking(size * 0.22)
            .foregroundStyle(color)
    }
}

// MARK: - The 5+1 dial

struct POPDial: View {
    var diameter: CGFloat = 220
    var lineWidth: CGFloat = 10
    /// Shows 1–5 and +1 around the dial.
    var labels = true
    /// Lights the segments in turn when it appears.
    var animated = true
    @State private var lit = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // A soft gold pool behind the ring.
            Circle()
                .fill(RadialGradient(colors: [C.gold.opacity(0.28), C.gold.opacity(0.05), .clear], center: .center,
                                     startRadius: 0, endRadius: diameter * 0.5))
                .frame(width: diameter, height: diameter)
            ForEach(0..<6, id: \.self) { i in segment(i) }
            if labels {
                ForEach(0..<6, id: \.self) { i in label(i) }
            }
            Image("pop_cut_ring")
                .resizable()
                .scaledToFit()
                .frame(width: diameter * 0.56)
                .rotationEffect(.degrees(8))
                .shadow(color: C.gold.opacity(0.35), radius: diameter * 0.08)
                .shadow(color: .black.opacity(0.5), radius: 8, y: 8)
        }
        .frame(width: diameter + (labels ? lineWidth * 2 + 36 : 0), height: diameter + (labels ? lineWidth * 2 + 36 : 0))
        .onAppear(perform: light)
        .accessibilityElement()
        .accessibilityLabel("Five months you pay, and a sixth month free from Palmonas")
    }

    private func segment(_ i: Int) -> some View {
        let gap = 0.014
        let on = i < lit
        let free = i == 5
        return Circle()
            .trim(from: Double(i) / 6 + gap, to: Double(i + 1) / 6 - gap)
            .stroke(on ? (free ? AnyShapeStyle(LinearGradient(colors: [Color(rgba: 0xFFF1CCFF), C.gold, C.goldDeep],
                                                                  startPoint: .top, endPoint: .bottom))
                               : AnyShapeStyle(C.blush.opacity(0.9)))
                       : AnyShapeStyle(Color.white.opacity(0.1)),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .frame(width: diameter, height: diameter)
            .shadow(color: free && on ? C.gold.opacity(0.8) : .clear, radius: 10)
            .animation(.spring(response: 0.45, dampingFraction: 0.7), value: lit)
    }

    private func label(_ i: Int) -> some View {
        let angle = (-90 + (Double(i) + 0.5) * 60) * .pi / 180
        let r = diameter / 2 + lineWidth / 2 + 16
        let free = i == 5
        return Text(free ? "+1" : "\(i + 1)")
            .font(free ? POPFont.emphasis : POPFont.caption)
            .foregroundStyle(free ? C.gold : (i < lit ? M.textPrimary : M.textTertiary))
            .offset(x: cos(angle) * r, y: sin(angle) * r)
            .animation(.easeOut(duration: 0.2), value: lit)
    }

    private func light() {
        guard animated, !reduceMotion else { lit = 6; return }
        lit = 0
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            for k in 1...6 {
                try? await Task.sleep(for: .milliseconds(k == 6 ? 420 : 170))
                lit = k
            }
        }
    }
}

// MARK: - Stores header banner

/// Stores' header banner for POP. Shares the try-on banner's frame (square art, centred story, white pill near the bottom)
/// but tells its own: the serif promise over the 5+1 dial, with what you pay and what Palmonas adds either side.
struct PalmonasPOPBanner: View {
    /// Extra room at the top where the status bar is taller than the art was laid out for.
    var drop: CGFloat = 0
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Color.clear
                .aspectRatio(1170.0 / 1169.0, contentMode: .fit)
                .overlay { GeometryReader { g in scene(g.size) } }
                .padding(.top, drop)
                .background(Color(rgba: 0x0E0B09FF))
                .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: R.cornerRadiusCorner20, bottomTrailingRadius: R.cornerRadiusCorner20))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Palmonas POP monthly SIP. Pay for 5 months, the 6th is on Palmonas. Redeem on 9KT gold jewellery.")
        .accessibilityHint("Starts a SIP")
        .accessibilityAddTraits(.isButton)
    }

    private func scene(_ size: CGSize) -> some View {
        let w = size.width, h = size.height
        return ZStack {
            LinearGradient(stops: [.init(color: Color(rgba: 0x0E0B09FF), location: 0), .init(color: C.plum, location: 0.55),
                                   .init(color: Color(rgba: 0x15100CFF), location: 1)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: w * 0.012) {
                POPType.eyebrow("Palmonas POP · Monthly SIP", size: w * 0.027)
                (Text("Pay for 5 months.\nThe ") + Text("6th").foregroundColor(C.gold)
                 + Text(" is on Palmonas."))
                    .font(POPType.serif(w * 0.078))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineSpacing(-w * 0.01)
                    .fixedSize()
            }
            .position(x: w / 2, y: h * 0.4)

            POPDial(diameter: w * 0.3, lineWidth: w * 0.022, labels: false)
                .position(x: w / 2, y: h * 0.68)

            sideNote(top: "You pay", value: "₹5,000 × 5", gold: false, w: w)
                .position(x: w * 0.16, y: h * 0.66)
            sideNote(top: "Palmonas adds", value: "+ ₹5,000", gold: true, w: w)
                .position(x: w * 0.84, y: h * 0.66)

            HStack(spacing: w * 0.015) {
                Text("Start SIP")
                Image(systemName: "chevron.right").font(.system(size: w * 0.032, weight: .bold))
            }
            .font(.custom("BeVietnamPro-SemiBold", size: w * 0.044))
            .foregroundStyle(M.textBlack)
            .padding(.horizontal, w * 0.07)
            .frame(height: w * 0.1)
            .background(.white, in: Capsule())
            .shadow(color: .black.opacity(0.5), radius: 10, y: 5)
            .position(x: w / 2, y: h * 0.898)
        }
    }

    private func sideNote(top: String, value: String, gold: Bool, w: CGFloat) -> some View {
        VStack(spacing: 2) {
            Text(top)
                .font(.custom("BeVietnamPro-Medium", size: w * 0.026))
                .foregroundStyle(C.blush.opacity(0.8))
            Text(value)
                .font(.custom("BeVietnamPro-Bold", size: w * 0.036))
                .foregroundStyle(gold ? C.gold : .white)
        }
        .fixedSize()
    }
}

// MARK: - Landing type scale

/// The landing's five text styles. Nothing on the landing uses any other size.
enum POPFont {
    /// Hero headline only. Philosopher: a soft, calligraphic humanist serif that reads elegant without Didone drama.
    static let display = Font.custom("Philosopher-Regular", size: 32, relativeTo: .title)
    /// One per sign-up screen, left-aligned under the top bar (`POPPageTitle`).
    static let pageTitle = Font.custom("Philosopher-Regular", size: 28, relativeTo: .title)
    /// Landing section titles.
    static let title = Font.custom("Philosopher-Regular", size: 24, relativeTo: .title2)
    /// The monthly amount, wherever it's the screen's one big number.
    static let amount = Font.custom("BeVietnamPro-SemiBold", size: 48, relativeTo: .largeTitle)
    /// Label and value rows inside cards.
    static let row = Font.custom("BeVietnamPro-Regular", size: 14, relativeTo: .subheadline)
    /// Row titles, buttons inside cards.
    static let emphasis = Font.custom("BeVietnamPro-SemiBold", size: 15, relativeTo: .subheadline)
    static let body = Font.custom("BeVietnamPro-Regular", size: 13, relativeTo: .footnote)
    /// Captions, labels and (uppercased, tracked) eyebrows.
    static let caption = Font.custom("BeVietnamPro-Medium", size: 11, relativeTo: .caption)
}

/// The one heading on every sign-up screen: a serif title, left-aligned, with an optional line under it.
struct POPPageTitle: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(POPFont.pageTitle)
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(POPFont.row)
                    .foregroundStyle(M.textSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Small tracked caps naming a card or group.
struct POPSectionLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(POPFont.caption)
            .tracking(1.6)
            .foregroundStyle(M.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Gold tracked caps over a serif title, centred: every landing section opens with this.
struct POPSectionHeader: View {
    let eyebrow: String
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                LinearGradient(colors: [POPColor.gold.opacity(0), POPColor.gold.opacity(0.6)], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 28, height: 1)
                Text(eyebrow.uppercased()).font(POPFont.caption).tracking(2.4).foregroundStyle(POPColor.gold)
                LinearGradient(colors: [POPColor.gold.opacity(0.6), POPColor.gold.opacity(0)], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 28, height: 1)
            }
            Text(title).font(POPFont.title).foregroundStyle(.white).multilineTextAlignment(.center)
            if let subtitle {
                Text(subtitle).font(POPFont.body).foregroundStyle(M.textSecondary).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Lit surface

/// A card lit from above: a gradient body, a bright top rim fading down, an inner sheen and a soft drop shadow.
struct POPSurface: ViewModifier {
    var radius: CGFloat = 20
    var top = Color(rgba: 0x1A1A1DFF)
    var bottom = Color(rgba: 0x111113FF)
    var rim = Color.white

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return content
            .background {
                shape.fill(LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom))
                    .overlay(alignment: .top) {
                        LinearGradient(colors: [Color.white.opacity(0.06), .clear], startPoint: .top, endPoint: .center)
                            .clipShape(shape)
                    }
                    .shadow(color: .black.opacity(0.3), radius: 14, y: 8)
            }
            .overlay(shape.strokeBorder(LinearGradient(colors: [rim.opacity(0.12), rim.opacity(0.02)], startPoint: .top, endPoint: .bottom),
                                        lineWidth: 1))
    }
}

extension View {
    func popSurface(radius: CGFloat = 20, top: Color = Color(rgba: 0x1A1A1DFF), bottom: Color = Color(rgba: 0x111113FF),
                    rim: Color = .white) -> some View {
        modifier(POPSurface(radius: radius, top: top, bottom: bottom, rim: rim))
    }
}

// MARK: - Gold button

/// The primary button, with a textured gold finish for the landing page.
struct POPGoldButtonStyle: ButtonStyle {
    enum Finish { case brushed, minted }

    var finish: Finish = .brushed
    @Environment(\.isEnabled) private var isEnabled

    private static let mintedShape = Capsule()

    private var buttonShape: AnyShape {
        finish == .minted ? AnyShape(Self.mintedShape) : AnyShape(Capsule())
    }

    private static let metal = LinearGradient(stops: [
        .init(color: Color(rgba: 0xB8924EFF), location: 0),
        .init(color: Color(rgba: 0xF3DDA6FF), location: 0.28),
        .init(color: Color(rgba: 0xFFF4D8FF), location: 0.46),
        .init(color: Color(rgba: 0xE2C384FF), location: 0.64),
        .init(color: Color(rgba: 0xC9A04EFF), location: 0.82),
        .init(color: Color(rgba: 0xE8CF9AFF), location: 1),
    ], startPoint: .leading, endPoint: .trailing)

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.custom("BeVietnamPro-SemiBold", size: 16, relativeTo: .callout))
            .foregroundStyle(isEnabled ? Color(rgba: 0x24180AFF) : M.buttonPrimaryLabelDisabled)
            .padding(.horizontal, R.spacingSpace24)
            .frame(minHeight: 52)
            .background {
                if !isEnabled {
                    buttonShape.fill(M.buttonPrimaryBackgroundDisabled)
                } else if finish == .minted {
                    mintedSurface
                } else {
                    Capsule()
                        .fill(Self.metal)
                        .overlay { POPBrushing().clipShape(Capsule()) }
                        .overlay {
                            LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0)], startPoint: .top, endPoint: .center)
                                .clipShape(Capsule())
                                .blendMode(.softLight)
                        }
                        .overlay(Capsule().strokeBorder(LinearGradient(colors: [.white.opacity(0.85), Color(rgba: 0x9C7A40FF).opacity(0.6)],
                                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1))
                        .shadow(color: C.gold.opacity(0.3), radius: 14, y: 6)
                }
            }
            .brightness(configuration.isPressed ? -0.06 : 0)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
            .contentShape(buttonShape)
    }

    private var mintedSurface: some View {
        Self.mintedShape
            .fill(C.gold)
            .overlay {
                GeometryReader { geometry in
                    Image("pop_gold_minted")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: geometry.size.height)
                }
                .accessibilityHidden(true)
            }
            .overlay {
                LinearGradient(colors: [.white.opacity(0.16), .clear, C.goldDeep.opacity(0.35)],
                               startPoint: .top, endPoint: .bottom)
            }
            .clipShape(Self.mintedShape)
            .overlay {
                Self.mintedShape.strokeBorder(
                    LinearGradient(colors: [Color(rgba: 0xFFF1CCFF), C.goldDeep, C.plumLine],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1
                )
            }
            .overlay {
                Self.mintedShape.inset(by: 2).strokeBorder(.white.opacity(0.35), lineWidth: R.stroke1Px)
            }
            .shadow(color: C.gold.opacity(0.24), radius: 10, y: 5)
    }
}

/// Fine horizontal streaks of light and shade, like brushed metal. The pattern is fixed, so it never shimmers.
struct POPBrushing: View {
    var body: some View {
        Canvas { ctx, size in
            var y: CGFloat = 0
            var i = 0
            while y < size.height {
                let n = abs(sin(Double(i) * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1)
                let light = i.isMultiple(of: 2)
                ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 0.6)),
                         with: .color((light ? Color.white : Color(rgba: 0x6A4A18FF)).opacity(0.05 + n * 0.12)))
                y += 1.1
                i += 1
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
