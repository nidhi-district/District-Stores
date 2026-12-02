import SwiftUI
import CoreImage.CIFilterBuiltins

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive

// MARK: - Palette

/// The Secret Drop's one palette: a near-black stage, a warm spotlight cream, and the DS text colours on top.
/// Body text stays on Mapped text tokens (textPrimary 19:1, textSecondary 8.6:1 on `ink`), so contrast clears WCAG AA.
enum CometPalette {
    static let ink = Color(rgba: 0x060608FF)
    static let inkRaised = Color(rgba: 0x0F0F12FF)
    static let hairline = Color.white.opacity(0.10)
    static let surface = Color.white.opacity(0.045)
    static let surfaceSelected = Color.white.opacity(0.09)
    /// Spotlight cream: selection, seal, numerals. 15.6:1 on ink.
    static let cream = Color(rgba: 0xEDE4D3FF)
    static let seal = Color(rgba: 0xD8CCB6FF)
    static let boxTop = Color(rgba: 0x202026FF)
    static let boxFoot = Color(rgba: 0x0B0B0EFF)
    static let warning = Color(rgba: 0xF09275FF)
    static let success = Color(rgba: 0x58E487FF)
    static let placeholder = Color(rgba: 0x15151AFF)
    /// Polished metal for display type: bright at the cap line, falling to steel. Its darkest stop is 5.6:1 on ink.
    static let chrome = LinearGradient(stops: [.init(color: .white, location: 0), .init(color: Color(rgba: 0xE9EAEEFF), location: 0.45),
                                               .init(color: Color(rgba: 0xA9ABB4FF), location: 0.8), .init(color: Color(rgba: 0x8E919BFF), location: 1)],
                                       startPoint: .top, endPoint: .bottom)
    /// For multi-line display text, where one gradient spans every line: a gentler fall so the last line stays bright.
    static let chromeSoft = LinearGradient(colors: [.white, Color(rgba: 0xD9DBE2FF)], startPoint: .top, endPoint: .bottom)
}

private typealias C = CometPalette

// MARK: - Type

enum CometFont {
    /// The landing title. Be Vietnam Pro, scaled with Dynamic Type.
    static func display(_ size: CGFloat) -> Font { .custom("BeVietnamPro-ExtraBold", size: size, relativeTo: .largeTitle) }
    static let section = Font.custom("BeVietnamPro-Bold", size: 22, relativeTo: .title2)
    static let eyebrow = Font.custom("BeVietnamPro-SemiBold", size: 11, relativeTo: .caption)
    static let numeral = Font.custom("BeVietnamPro-SemiBold", size: 28, relativeTo: .title)
}

struct CometSectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(CometFont.section)
            .tracking(-0.3)
            .foregroundStyle(M.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

struct CometEyebrow: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(CometFont.eyebrow)
            .tracking(1.6)
            .foregroundStyle(C.cream)
    }
}

// MARK: - Images

/// Asset image decoded off the main thread at the size it's shown, with a placeholder tone while it loads and a
/// labelled placeholder if the asset is missing. Fills whatever frame it's given; `zoom` and `focus` crop into it.
struct CometImage: View {
    let name: String
    /// Longest side to decode at, in pixels. Thumbnails decode small, so mid-range phones don't hold full photos.
    var maxPixel: CGFloat = 1200
    var zoom: CGFloat = 1
    var focus: UnitPoint = .center

    @State private var image: UIImage?
    @State private var missing = false

    private static let cache = NSCache<NSString, UIImage>()

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .scaleEffect(zoom, anchor: focus)
                        .transition(.opacity)
                } else if missing {
                    CometMissingImage(name: name)
                } else {
                    C.placeholder
                }
            }
            .clipped()
            .task(id: name) { await load() }
    }

    private func load() async {
        let key = "\(name)@\(Int(maxPixel))" as NSString
        if let hit = Self.cache.object(forKey: key) {
            image = hit
            return
        }
        let name = name, maxPixel = maxPixel
        let decoded: UIImage? = await Task.detached(priority: .userInitiated) {
            guard let source = UIImage(named: name) else { return nil }
            let pixels = CGSize(width: source.size.width * source.scale, height: source.size.height * source.scale)
            let ratio = min(1, maxPixel / max(pixels.width, pixels.height))
            if ratio < 1 {
                return source.preparingThumbnail(of: CGSize(width: (pixels.width * ratio).rounded(), height: (pixels.height * ratio).rounded()))
            }
            return source.preparingForDisplay() ?? source
        }.value
        if let decoded {
            Self.cache.setObject(decoded, forKey: key)
            withAnimation(.easeOut(duration: 0.35)) { image = decoded }
        } else {
            missing = true
        }
    }
}

/// Neutral, clearly labelled stand-in for an asset that hasn't been supplied.
struct CometMissingImage: View {
    let name: String

    var body: some View {
        ZStack {
            C.placeholder
            VStack(spacing: 6) {
                Image(systemName: "photo")
                    .font(.system(size: 18, weight: .regular))
                Text(CometUI.imageMissing)
                    .backstageText(.label3)
                Text(name)
                    .backstageText(.finePrint1)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(M.textSecondary)
            .padding(8)
        }
        .overlay(Rectangle().strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 4])).foregroundStyle(C.hairline))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(CometUI.imageMissing): \(name)")
    }
}

// MARK: - Status bar scrim

extension View {
    /// Keeps scrolled content off the clock and battery: the stage colour fading down from the top edge.
    func cometStatusScrim() -> some View {
        overlay(alignment: .top) {
            // 20pt below the safe-area edge, stretched up to the top of the screen: solid behind the status bar,
            // fading out just under it.
            // A fixed-height view doesn't stretch into the safe area, so the gradient is the flexible background of a
            // 20pt spacer and does.
            Color.clear
                .frame(height: 20)
                .frame(maxWidth: .infinity)
                .background {
                    LinearGradient(stops: [.init(color: CometPalette.ink.opacity(0.94), location: 0),
                                           .init(color: CometPalette.ink.opacity(0.8), location: 0.7),
                                           .init(color: CometPalette.ink.opacity(0), location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                        .ignoresSafeArea(edges: .top)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Scroll reveal

/// Sections rise in gently as they come up from below. Off under Reduce Motion and VoiceOver, so nothing is ever hidden
/// from someone who can't see it arrive.
private struct CometReveal: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    func body(content: Content) -> some View {
        if reduceMotion || voiceOver {
            content
        } else {
            content.scrollTransition(.animated(.easeOut(duration: 0.6)).threshold(.visible(0.1))) { view, phase in
                view
                    .opacity(phase == .bottomTrailing ? 0 : 1)
                    .offset(y: phase == .bottomTrailing ? 28 : 0)
            }
        }
    }
}

extension View {
    func cometReveal() -> some View { modifier(CometReveal()) }
}

// MARK: - Countdown

/// The live countdown: to opening (teaser), to close (live), to doors (closed). Runs on server time.
struct CometCountdownView: View {
    @Environment(CometDropStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            content(at: store.now())
        }
    }

    @ViewBuilder
    private func content(at now: Date) -> some View {
        if case .failed = store.loadState {
            HStack(spacing: R.spacingSpace12) {
                Text(CometUI.loadFailed).backstageText(.body3).foregroundStyle(M.textSecondary)
                Button(CometUI.tryAgain) { Task { await store.load() } }
                    .buttonStyle(BackstageTextButtonStyle())
            }
        } else if let phase = store.phase(at: now) {
            if let target = store.schedule.countdownTarget(for: phase) {
                let c = CometCountdown(from: now, to: target)
                VStack(alignment: .leading, spacing: R.spacingSpace12) {
                    CometEyebrow(label(phase))
                    HStack(spacing: R.spacingSpace8) {
                        ForEach(0..<4, id: \.self) { i in cell(c.values[i], CometUI.units[i]) }
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(label(phase)) \(c.spoken)")
                .accessibilityAddTraits(.updatesFrequently)
            } else {
                HStack(spacing: R.spacingSpace8) {
                    Circle().fill(phase == .event ? C.success : M.iconTertiary).frame(width: 8, height: 8)
                    Text(phase == .event ? CometUI.doorsOpen : CometUI.ended)
                        .backstageText(.title3)
                        .foregroundStyle(M.textPrimary)
                }
                .accessibilityElement(children: .combine)
            }
        } else {
            // Loading: the same frame, so nothing jumps when the time arrives.
            VStack(alignment: .leading, spacing: R.spacingSpace12) {
                CometEyebrow(CometUI.loading)
                HStack(spacing: R.spacingSpace8) {
                    ForEach(0..<4, id: \.self) { i in cell(nil, CometUI.units[i]) }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(CometUI.loading)
        }
    }

    private func label(_ phase: CometDropPhase) -> String {
        switch phase {
        case .teaser: CometUI.opensIn
        case .live: CometUI.closesIn
        default: CometUI.doorsOpenIn
        }
    }

    private func cell(_ value: Int?, _ unit: String) -> some View {
        VStack(spacing: 2) {
            Text(value.map { String(format: "%02d", $0) } ?? "––")
                .font(CometFont.numeral)
                .monospacedDigit()
                .foregroundStyle(C.chrome)
                .shadow(color: .white.opacity(0.18), radius: 8)
                .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
                .animation(reduceMotion ? nil : .snappy, value: value)
            Text(unit)
                .backstageText(.label3)
                .foregroundStyle(M.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, R.spacingSpace12)
        .background(C.surface, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner12, style: .continuous).strokeBorder(C.hairline, lineWidth: R.stroke1Px))
    }
}

// MARK: - Accordion

struct CometAccordionRow<Content: View>: View {
    let title: String
    let open: Bool
    let toggle: () -> Void
    /// Ink text and rules, for rows on paper.
    var ink = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: toggle) {
                HStack(alignment: .top, spacing: R.spacingSpace12) {
                    Text(title)
                        .backstageText(.label1)
                        .foregroundStyle(ink ? CometWorld.ink : M.textPrimary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ink ? CometWorld.ink : M.iconSecondary)
                        .rotationEffect(.degrees(open ? 180 : 0))
                        .padding(.top, 4)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, R.spacingSpace16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(open ? "Expanded" : "Collapsed")
            if open {
                content
                    .padding(.bottom, R.spacingSpace16)
                    .transition(.opacity)
            }
            if !ink { Rectangle().fill(C.hairline).frame(height: R.stroke1Px) }
        }
        .clipped()
    }
}

// MARK: - QR

/// Draws the backend's entry token as a QR code with Apple's built-in generator. The token, not the drawing, is the
/// credential; the production app would use its existing ticket QR component here.
struct CometQRCode: View {
    let token: String
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
            } else {
                Color.white
            }
        }
        .task(id: token) { image = Self.render(token) }
    }

    static func render(_ token: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(token.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 12, y: 12)),
              let cg = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

// MARK: - Inline notices

struct CometNotice: View {
    enum Tone { case neutral, warning, pending }
    let tone: Tone
    let text: String
    var detail: String? = nil
    var actionTitle: String? = nil
    var action: () -> Void = {}

    var body: some View {
        HStack(alignment: .top, spacing: R.spacingSpace12) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .padding(.top, 1)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: R.spacingSpace4) {
                Text(text).backstageText(.label2).foregroundStyle(M.textPrimary)
                if let detail {
                    Text(detail).backstageText(.body3).foregroundStyle(M.textSecondary)
                }
                if let actionTitle {
                    Button(actionTitle, action: action)
                        .buttonStyle(BackstageTextButtonStyle())
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(R.spacingSpace12)
        .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner12, style: .continuous).strokeBorder(tint.opacity(0.25), lineWidth: R.stroke1Px))
        .accessibilityElement(children: .contain)
    }

    private var symbol: String {
        switch tone {
        case .neutral: "info.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .pending: "clock.fill"
        }
    }

    private var tint: Color {
        switch tone {
        case .neutral: M.iconSecondary
        case .warning: C.warning
        case .pending: C.cream
        }
    }
}

/// The refund rule, always in plain view before payment.
struct CometRefundLine: View {
    var body: some View {
        HStack(alignment: .top, spacing: R.spacingSpace8) {
            Image(systemName: "info.circle")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(M.iconSecondary)
                .padding(.top, 2)
                .accessibilityHidden(true)
            Text(CometCopy.nonRefundable)
                .backstageText(.finePrint1)
                .foregroundStyle(M.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}
