import SwiftUI

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive
private typealias W = CometWorld

// MARK: - Design language (Figma "Updated 30 OCT")

/// The page's one palette: the DS stage, a single Doom-green accent, and the design's text greys.
enum CometGreen {
    static let base = Color(rgba: 0x131316FF)
    static let accent = Color(rgba: 0x52DC36FF)
    static let deep = Color(rgba: 0x2C761DFF)
    static let floor = Color(rgba: 0x1C291AFF)
    /// Body copy on the stage (design: white 60%).
    static let body = Color.white.opacity(0.6)
    /// FAQ answers (design: text/tertiary, white 50%).
    static let tertiary = Color(rgba: 0xF7F7F780)
}

enum CometType {
    /// Odibee Sans: the section titles.
    static func odibee(_ size: CGFloat) -> Font { .custom("OdibeeSans-Regular", size: size, relativeTo: .title) }
    static let title2 = Font.custom("BeVietnamPro-SemiBold", size: 18, relativeTo: .title3)
    static let title4 = Font.custom("BeVietnamPro-SemiBold", size: 14, relativeTo: .subheadline)
    static let body2 = Font.custom("BeVietnamPro-Regular", size: 14, relativeTo: .body)
    static let body3 = Font.custom("BeVietnamPro-Regular", size: 12, relativeTo: .footnote)
    static let small = Font.custom("BeVietnamPro-Regular", size: 11, relativeTo: .caption)
    static let separator = Font.custom("BeVietnamPro-Medium", size: 12, relativeTo: .caption)
    static let button1 = Font.custom("BeVietnamPro-SemiBold", size: 16, relativeTo: .body)
}

/// Text filled with one of the design's metallic green textures (comet_tex_*), with the design's soft bloom.
struct TexturedText: View {
    let text: String
    let font: Font
    var texture = "comet_tex_howto"
    var tracking: CGFloat = 0

    var body: some View {
        Text(text)
            .font(font)
            .tracking(tracking)
            .foregroundStyle(.clear)
            .overlay {
                Image(texture)
                    .resizable()
                    .mask { Text(text).font(font).tracking(tracking) }
            }
            .shadow(color: CometGreen.accent.opacity(0.45), radius: 1.5)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
    }
}

/// "—— Title ——": a textured Odibee title between two hairlines that fade outward.
struct GreenSectionTitle: View {
    let text: String
    var texture = "comet_tex_howto"
    var size: CGFloat = 28

    var body: some View {
        HStack(spacing: 10) {
            rule(leading: true)
            TexturedText(text: text, font: CometType.odibee(size), texture: texture, tracking: size * 0.02)
                .fixedSize()
            rule(leading: false)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func rule(leading: Bool) -> some View {
        LinearGradient(colors: [CometGreen.accent.opacity(0), CometGreen.accent.opacity(0.7)],
                       startPoint: leading ? .leading : .trailing, endPoint: leading ? .trailing : .leading)
            .frame(width: 87, height: 1)
            .accessibilityHidden(true)
    }
}

/// The design's panel: top-left corner cut away, a grey wash fading down, a green edge fading out, a soft drop.
struct ChamferPanel: Shape {
    var cut: CGFloat = 30

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + cut * 0.8, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cut * 1.2))
        p.closeSubpath()
        return p
    }
}

private extension View {
    func chamferPanel(cut: CGFloat = 30) -> some View {
        background {
            ChamferPanel(cut: cut)
                .fill(LinearGradient(colors: [Color(rgba: 0xD9D9D9FF).opacity(0.13), Color(rgba: 0x737373FF).opacity(0)],
                                     startPoint: .top, endPoint: .bottom))
                .shadow(color: .black.opacity(0.25), radius: 32, y: 4)
        }
        .overlay {
            ChamferPanel(cut: cut)
                .stroke(LinearGradient(colors: [CometGreen.accent.opacity(0.2), CometGreen.deep.opacity(0)], startPoint: .top, endPoint: .bottom),
                        lineWidth: 1)
        }
    }
}

// MARK: - Stores header banner

/// The Secret Drop's page in the Stores header carousel: the box stack in the design's hero photo, with the title over
/// the dark floor. Same frame as the other header banners (square art, white pill near the bottom).
struct CometDropBanner: View {
    var drop: CGFloat = 0
    var config: CometDropConfig = .standard
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Color.clear
                .aspectRatio(1170.0 / 1169.0, contentMode: .fit)
                .overlay { GeometryReader { g in scene(g.size) } }
                .padding(.top, drop)
                .background(CometGreen.base)
                .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: R.cornerRadiusCorner20, bottomTrailingRadius: R.cornerRadiusCorner20))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(CometUI.bannerEyebrow). \(config.title)")
        .accessibilityHint(CometUI.bannerHint)
        .accessibilityAddTraits(.isButton)
    }

    private func scene(_ size: CGSize) -> some View {
        let w = size.width, h = size.height
        return ZStack {
            CometImage(name: "comet_header_seven", maxPixel: 1200)
                .frame(width: w, height: h)
                .offset(y: -h * 0.08)
            LinearGradient(stops: [.init(color: CometGreen.base.opacity(0.7), location: 0), .init(color: .clear, location: 0.22),
                                   .init(color: .clear, location: 0.42), .init(color: CometGreen.base.opacity(0.95), location: 0.64),
                                   .init(color: CometGreen.base, location: 1)],
                           startPoint: .top, endPoint: .bottom)
            VStack(spacing: w * 0.02) {
                Image(config.logoImage).resizable().scaledToFit().frame(height: w * 0.08)
                Text(config.title)
                    .font(.custom("BeVietnamPro-SemiBold", fixedSize: w * 0.05))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .padding(.horizontal, w * 0.14)
            }
            .position(x: w / 2, y: h * 0.71)
            HStack(spacing: w * 0.015) {
                Text(CometUI.bannerPill)
                Image(systemName: "chevron.right").font(.system(size: w * 0.032, weight: .bold))
            }
            .font(.custom("BeVietnamPro-SemiBold", fixedSize: w * 0.044))
            .foregroundStyle(M.textBlack)
            .padding(.horizontal, w * 0.07)
            .frame(height: w * 0.1)
            .background(.white, in: Capsule())
            .shadow(color: .black.opacity(0.5), radius: 10, y: 5)
            .position(x: w / 2, y: h * 0.898)
        }
    }
}

// MARK: - Landing

/// Screen 1, after the Figma frame "Updated 30 OCT": hero, how to enter, the collection, District benefits, FAQs and
/// the levitating boxes, on the dark stage with one green accent. The brief's dates, stores and refund rule sit in
/// their own panel so they're never behind a tap.
struct CometLandingView: View {
    let close: () -> Void
    @Environment(CometDropStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scrolled = false
    @State private var openFAQ: Int?
    @State private var termsOpen = false
    @State private var trackedView = false
    @State private var heroIn = false
    @State private var endOnScreen = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                dates.padding(.top, 40)
                howTo.padding(.top, 56)
                CometCollectionSection().padding(.top, 64)
                benefits.padding(.top, 64)
                faqs.padding(.top, 64)
                ending.padding(.top, 40)
            }
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .modifier(CometDebugAnchor())
        .ignoresSafeArea(edges: .top)
        .background { backdrop }
        .overlay(alignment: .top) { header }
        .safeAreaInset(edge: .bottom, spacing: 0) { stickyCTA }
        .onAppear(perform: trackView)
        .onChange(of: store.loadState) { trackView() }
        .onChange(of: store.introDone, initial: true) { _, done in
            guard done, !heroIn else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.9)) { heroIn = true }
        }
    }

    private func trackView() {
        guard !trackedView, let phase = store.currentPhase else { return }
        trackedView = true
        CometAnalytics.track(.pageView(screen: "landing", phase: phase, source: "stores_banner"))
    }

    /// The stage, with the design's green glows behind the hero and the collection.
    private var backdrop: some View {
        ZStack(alignment: .top) {
            CometGreen.base
            RadialGradient(colors: [CometGreen.floor, .clear], center: .center, startRadius: 0, endRadius: 260)
                .frame(width: 520, height: 520)
                .offset(x: 140, y: 470)
            RadialGradient(colors: [CometGreen.deep.opacity(0.35), .clear], center: .center, startRadius: 0, endRadius: 300)
                .frame(width: 600, height: 600)
                .offset(x: 60, y: 1080)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    // MARK: Header

    /// Close on the left; the Comet logo slides into the middle once the hero's logo has scrolled away.
    private var header: some View {
        HStack {
            GlassIconButton(systemName: "xmark", label: CometUI.close, action: close)
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .overlay {
            Image(store.config.logoImage)
                .resizable()
                .scaledToFit()
                .frame(height: 22)
                .opacity(scrolled ? 1 : 0)
                .offset(y: scrolled ? 0 : 8)
                .accessibilityLabel("Comet")
        }
        .padding(.horizontal, R.spacingSpace16)
        .padding(.top, R.spacingSpace4)
        .padding(.bottom, R.spacingSpace8)
        .background {
            ZStack {
                if scrolled {
                    Rectangle().fill(.ultraThinMaterial)
                    CometGreen.base.opacity(0.75)
                }
            }
            .ignoresSafeArea(edges: .top)
        }
        .animation(.easeOut(duration: 0.25), value: scrolled)
    }

    // MARK: Hero

    private var hero: some View {
        VStack(spacing: 12) {
            Image(store.config.logoImage)
                .resizable()
                .scaledToFit()
                .frame(width: 157)
                .accessibilityLabel("Comet")
                .onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView).maxY < 90 } action: { scrolled = $0 }
            VStack(spacing: 11) {
                Text(store.config.title)
                    .font(CometType.title2)
                    .tracking(-0.18)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 264)
                    .accessibilityAddTraits(.isHeader)
                Text(CometCopy.description)
                    .font(CometType.body2)
                    .lineSpacing(4)
                    .foregroundStyle(M.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            spotsStrip
            countdown.padding(.top, 12)
            if store.isOffline {
                CometNotice(tone: .neutral, text: CometUI.offlineStale, actionTitle: CometUI.tryAgain) {
                    Task { await store.load() }
                }
            }
            if store.booking != nil { bookingShortcut }
        }
        .padding(.horizontal, 26)
        .padding(.top, 400)
        .background(alignment: .top) { heroArt }
    }

    /// The box stack (Copy of 14) coming up out of the dark, the Avengers Doomsday lockup above it.
    private var heroArt: some View {
        ZStack(alignment: .top) {
            // Fitted by width (never stretched), riding up so its top edge sits behind the status bar as in the frame.
            CometImage(name: "comet_header_seven", maxPixel: 1400)
                .aspectRatio(3114.0 / 3892.0, contentMode: .fit)
                .frame(maxWidth: .infinity)
                .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.58),
                                             .init(color: .clear, location: 0.86)], startPoint: .top, endPoint: .bottom))
                .overlay {
                    LinearGradient(colors: [CometGreen.base, .clear], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.2))
                }
                .scaleEffect(heroIn ? 1 : 1.05)
                .opacity(heroIn ? 1 : 0)
                .offset(y: 4)
            Image("comet_avdd_logo")
                .resizable()
                .scaledToFit()
                .frame(width: 138)
                .padding(.top, 59)
                .opacity(heroIn ? 1 : 0)
                .accessibilityLabel("Avengers Doomsday")
        }
        .ignoresSafeArea(edges: .top)
        .accessibilityElement(children: .contain)
    }

    /// "100 SPOTS PER CITY" on a grey band that fades at both ends.
    private var spotsStrip: some View {
        Text(CometUI.spotsStrip.uppercased())
            .font(CometType.separator)
            .tracking(1.2)
            .foregroundStyle(.white)
            .frame(width: 304, height: 23)
            .background {
                LinearGradient(colors: [Color(rgba: 0xA6A6A600), Color(rgba: 0xA6A6A6FF), Color(rgba: 0xA6A6A600)], startPoint: .leading, endPoint: .trailing)
                    .opacity(0.4)
                    .blendMode(.colorBurn)
            }
    }

    // MARK: Countdown

    private var countdown: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let now = store.now()
            if case .failed = store.loadState {
                HStack(spacing: R.spacingSpace12) {
                    Text(CometUI.loadFailed).font(CometType.body3).foregroundStyle(CometGreen.body)
                    Button(CometUI.tryAgain) { Task { await store.load() } }.buttonStyle(BackstageTextButtonStyle())
                }
            } else if let phase = store.phase(at: now) {
                if let target = store.schedule.countdownTarget(for: phase) {
                    let c = CometCountdown(from: now, to: target)
                    countdownRow(countdownLabel(phase), c.values)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(countdownLabel(phase)) \(c.spoken)")
                        .accessibilityAddTraits(.updatesFrequently)
                } else {
                    TexturedText(text: phase == .event ? CometUI.doorsOpen : CometUI.ended, font: CometType.odibee(28))
                }
            } else {
                countdownRow(CometUI.loading, nil)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(CometUI.loading)
            }
        }
    }

    private func countdownLabel(_ phase: CometDropPhase) -> String {
        switch phase {
        case .teaser: CometUI.opensIn
        case .live: CometUI.closesIn
        default: CometUI.doorsOpenIn
        }
    }

    private func countdownRow(_ label: String, _ values: [Int]?) -> some View {
        VStack(spacing: 8) {
            Text(label.uppercased())
                .font(CometType.separator).tracking(1.2)
                .foregroundStyle(CometGreen.body)
            HStack(alignment: .top, spacing: 0) {
                ForEach(0..<4, id: \.self) { i in
                    VStack(spacing: 2) {
                        TexturedText(text: values.map { String(format: "%02d", $0[i]) } ?? "--", font: CometType.odibee(40), texture: "comet_tex_explore")
                            .monospacedDigit()
                        Text(CometUI.units[i]).font(CometType.small).foregroundStyle(CometGreen.body)
                    }
                    .frame(maxWidth: .infinity)
                    if i < 3 {
                        Text(":").font(CometType.odibee(32)).foregroundStyle(CometGreen.accent.opacity(0.4)).padding(.top, 4)
                    }
                }
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 8)
            .chamferPanel(cut: 18)
        }
    }

    private var bookingShortcut: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let isEvent = store.phase(at: store.now()) == .event
            if let booking = store.booking, let edition = store.config.edition(booking.editionID) {
                Button { store.path.append(.pass) } label: {
                    HStack(spacing: 14) {
                        Image("comet_icon_qr").resizable().scaledToFit().frame(width: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text((booking.status == .confirmed ? (isEvent ? CometUI.showQR : CometUI.viewBooking) : CometUI.paymentPending).uppercased())
                                .font(CometType.title4).foregroundStyle(CometGreen.accent)
                            Text(edition.name).font(CometType.small).foregroundStyle(CometGreen.body)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(CometGreen.body)
                    }
                    .padding(14)
                    .chamferPanel(cut: 18)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: Dates and stores

    private var dates: some View {
        VStack(spacing: 18) {
            GreenSectionTitle(text: CometUI.datesTitle, texture: "comet_tex_howto")
            CometVenueTicket()
        }
    }

    // MARK: How to enter

    private var howTo: some View {
        let icons = ["comet_icon_explore", "comet_icon_qr", "comet_icon_bag", "comet_icon_tag"]
        return VStack(spacing: 15) {
            GreenSectionTitle(text: CometUI.howToEnter, texture: "comet_tex_howto")
            VStack(alignment: .leading, spacing: 38) {
                ForEach(0..<4, id: \.self) { i in
                    HStack(alignment: .center, spacing: 18) {
                        Image(icons[i])
                            .resizable()
                            .scaledToFit()
                            .frame(width: 48, height: 56)
                            .frame(width: 65, height: 74)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            TexturedText(text: CometUI.stepTitles[i].uppercased(), font: CometType.title4, texture: "comet_tex_step\(i + 1)", tracking: -0.24)
                            Text(CometCopy.howTo[i])
                                .font(CometType.small)
                                .lineSpacing(5)
                                .foregroundStyle(CometGreen.body)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                    .cometReveal()
                }
            }
            .background(alignment: .topLeading) { rail }
            .padding(.horizontal, 22)
            .padding(.vertical, 28)
            .chamferPanel()
            .padding(.horizontal, 22)
        }
    }

    /// The dotted green line joining the step icons.
    private var rail: some View {
        Rectangle()
            .stroke(style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
            .fill(LinearGradient(colors: [Color(rgba: 0x082D00FF), Color(rgba: 0x1B7309FF), Color(rgba: 0x082D00FF)], startPoint: .top, endPoint: .bottom))
            .frame(width: 0.8)
            .padding(.vertical, 60)
            .offset(x: 32.5)
            .accessibilityHidden(true)
    }

    // MARK: District benefits

    /// Not drawn in the frame yet: cards in the same language as "How to enter", one per benefit.
    private var benefits: some View {
        let icons = ["comet_icon_explore", "comet_icon_bag", "comet_icon_qr", "comet_icon_tag"]
        return VStack(spacing: 20) {
            GreenSectionTitle(text: CometCopy.benefitsTitle, texture: "comet_tex_benefits")
            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(CometCopy.benefits.indices, id: \.self) { i in
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(alignment: .top) {
                                Image(icons[i]).resizable().scaledToFit().frame(width: 46, height: 54)
                                    .accessibilityHidden(true)
                                Spacer()
                                TexturedText(text: String(format: "%02d", i + 1), font: CometType.odibee(34), texture: "comet_tex_benefits")
                                    .accessibilityHidden(true)
                            }
                            Text(CometCopy.benefits[i])
                                .font(CometType.body3)
                                .lineSpacing(5)
                                .foregroundStyle(.white.opacity(0.82))
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                        .padding(18)
                        .frame(width: 244, height: 236, alignment: .topLeading)
                        .chamferPanel(cut: 24)
                        .scrollTransition(axis: .horizontal) { c, phase in c.opacity(phase.isIdentity ? 1 : 0.5).scaleEffect(phase.isIdentity ? 1 : 0.96) }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.viewAligned)
            .safeAreaPadding(.horizontal, 22)
        }
    }

    // MARK: FAQs

    private var faqs: some View {
        VStack(spacing: 32) {
            GreenSectionTitle(text: CometUI.faqTitle, texture: "comet_tex_benefits")
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(CometCopy.faqs.enumerated()), id: \.offset) { i, faq in
                    faqRow(faq.q, open: openFAQ == i, toggle: { toggleFAQ(i) }) {
                        Text(faq.a).font(CometType.body3).lineSpacing(6).foregroundStyle(CometGreen.tertiary)
                    }
                    Rectangle().fill(Color.white.opacity(0.1)).frame(height: 1)
                }
                faqRow(CometCopy.termsTitle, open: termsOpen,
                       toggle: { withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { termsOpen.toggle() } }) {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(CometCopy.terms, id: \.self) { term in
                            HStack(alignment: .top, spacing: 6) {
                                Text("•").accessibilityHidden(true)
                                Text(term).fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .font(CometType.body3).lineSpacing(5).foregroundStyle(CometGreen.tertiary)
                }
            }
            .padding(.horizontal, 24)
        }
    }

    private func faqRow<Answer: View>(_ q: String, open: Bool, toggle: @escaping () -> Void, @ViewBuilder answer: () -> Answer) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: toggle) {
                HStack(alignment: .top) {
                    Text(q)
                        .font(CometType.title4)
                        .tracking(-0.24)
                        .lineSpacing(4)
                        .foregroundStyle(M.textPrimary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(M.iconSecondary)
                        .rotationEffect(.degrees(open ? 180 : 0))
                        .frame(width: 24, height: 24)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(open ? "Expanded" : "Collapsed")
            if open {
                answer().fixedSize(horizontal: false, vertical: true).transition(.opacity)
            }
        }
    }

    private func toggleFAQ(_ i: Int) {
        let opening = openFAQ != i
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { openFAQ = opening ? i : nil }
        if opening { CometAnalytics.track(.faqOpened(index: i)) }
    }

    // MARK: End of scroll

    /// The closing line, then three boxes rising into the air over a green-lit floor (the supplied 3D models).
    private var ending: some View {
        VStack(spacing: 0) {
            TexturedText(text: CometCopy.closingLine, font: CometType.odibee(30), texture: "comet_tex_benefits", tracking: 0.6)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
                .accessibilityAddTraits(.isHeader)
            ZStack {
                RadialGradient(colors: [CometGreen.floor, Color(rgba: 0x141812FF), .clear], center: UnitPoint(x: 0.5, y: 0.9), startRadius: 0, endRadius: 320)
                CometLevitateScene(active: endOnScreen, reduceMotion: reduceMotion)
                    .accessibilityHidden(true)
                LinearGradient(colors: [CometGreen.base, CometGreen.base.opacity(0.15)], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.25))
                    .allowsHitTesting(false)
            }
            .frame(height: 460)
            .cometOnScreen($endOnScreen)
        }
    }

    // MARK: Sticky button

    private var stickyCTA: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let phase = store.phase(at: store.now())
            Button(action: primaryAction) {
                Text(primaryLabel(phase))
            }
            .buttonStyle(ShoeBoxButtonStyle(logo: store.config.logoImage))
            .padding(.horizontal, 16)
            .padding(.top, 30)
            .padding(.bottom, 8)
            .background {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).ignoresSafeArea(edges: .bottom)
            }
        }
    }

    private func primaryLabel(_ phase: CometDropPhase?) -> String {
        if let booking = store.booking {
            return booking.status == .confirmed && phase == .event ? CometUI.showQR : CometUI.viewBooking
        }
        return phase == .live ? CometUI.reserve(store.config.reserveAmount) : CometCopy.collectionTitle
    }

    private func primaryAction() {
        store.path.append(store.booking == nil ? .product : .pass)
    }
}

/// The main button as a shoe box: a green lid with the Comet mark, a paper-white box under it carrying the label, and
/// the box's side and base drawn in depth. Pressing lifts the lid and lets light out of the box; releasing shuts it.
struct ShoeBoxButtonStyle: ButtonStyle {
    var logo: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let depth: CGFloat = 6
    private let lidHeight: CGFloat = 16
    private let overhang: CGFloat = 4

    func makeBody(configuration: Configuration) -> some View {
        let open = configuration.isPressed && !reduceMotion
        return VStack(spacing: 0) {
            lid(open: open)
                .zIndex(1)
            body(configuration.label, pressed: configuration.isPressed)
        }
        .padding(.top, 6)
        .contentShape(Rectangle())
        .animation(.spring(response: 0.28, dampingFraction: 0.6), value: configuration.isPressed)
        .sensoryFeedback(.impact(weight: .medium), trigger: configuration.isPressed) { _, pressed in pressed }
    }

    /// The lid: wider than the box, a green gradient with a sheen, a dark rim at the bottom edge and the mark on top.
    private func lid(open: Bool) -> some View {
        ZStack {
            // Lid depth, under and to the right.
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(Color(rgba: 0x14350DFF))
                .offset(x: depth * 0.6, y: depth * 0.5)
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(LinearGradient(colors: [Color(rgba: 0x6BEA52FF), CometGreen.accent, CometGreen.deep],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(alignment: .top) {
                    LinearGradient(colors: [.white.opacity(0.45), .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: 4)
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                }
                .overlay(alignment: .bottom) { Rectangle().fill(.black.opacity(0.35)).frame(height: 1.5) }
            Image(logo)
                .resizable()
                .scaledToFit()
                .frame(height: 9)
                .colorMultiply(Color(rgba: 0x0E2A08FF))
                .opacity(0.8)
        }
        .frame(height: lidHeight)
        .padding(.horizontal, -overhang)
        .rotationEffect(.degrees(open ? -4 : 0), anchor: .trailing)
        .offset(y: open ? -9 : 0)
        .accessibilityHidden(true)
    }

    /// The box: paper white, a printed seam down each end, light spilling from the top when the lid is up.
    private func body(_ label: Configuration.Label, pressed: Bool) -> some View {
        label
            .font(CometType.button1)
            .foregroundStyle(Color(rgba: 0x131316FF))
            .frame(maxWidth: .infinity, minHeight: 44)
            .background {
                ZStack {
                    // Side and base, in depth.
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color(rgba: 0x8E9092FF))
                        .offset(x: depth, y: depth)
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(LinearGradient(colors: [Color(rgba: 0xFFFFFFFF), Color(rgba: 0xE7E7E9FF)], startPoint: .top, endPoint: .bottom))
                    // Printed end seams.
                    HStack {
                        Rectangle().fill(CometGreen.accent).frame(width: 5)
                        Spacer()
                        Rectangle().fill(CometGreen.accent).frame(width: 5)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    // Shadow cast by the lid, and the glow when it lifts.
                    VStack(spacing: 0) {
                        LinearGradient(colors: [pressed ? CometGreen.accent.opacity(0.55) : .black.opacity(0.18), .clear],
                                       startPoint: .top, endPoint: .bottom)
                            .frame(height: 12)
                        Spacer(minLength: 0)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
            }
            .shadow(color: pressed ? CometGreen.accent.opacity(0.5) : .clear, radius: 14, y: -6)
            .offset(x: pressed ? 2 : 0, y: pressed ? 2 : 0)
    }
}

struct ComicPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// Debug builds accept `-cometAnchor <0…1>` to open the landing and product page part of the way down (screenshots).
/// Applied only when the argument is passed, so normal runs keep the system's own scroll behaviour.
struct CometDebugAnchor: ViewModifier {
    func body(content: Content) -> some View {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-cometAnchor"), i + 1 < args.count, let y = Double(args[i + 1]) {
            content.defaultScrollAnchor(UnitPoint(x: 0.5, y: y))
        } else {
            content
        }
        #else
        content
        #endif
    }
}
