import SwiftUI
import Observation

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive

/// District × Palmonas POP ("Pay 5, get 6"): a monthly SIP towards Palmonas 9KT gold jewellery. Opens from the Stores
/// header banner. Intro → amount → address → nominee → summary → District checkout → plan live.
///
/// Follows `District_Palmonas_POP_Wireframes.html`, plus the trust markers fintech savings apps lean on: a partner lockup,
/// live maths with no hidden charges, the exact payment calendar, plain-language "things to note", privacy notes on
/// personal data, and a receipt with a plan ID at the end.

// MARK: - Palette

/// POP's one palette: warm espresso blacks, bronze surfaces, polished gold and ivory (the names keep the wireframe's roles).
enum POPColor {
    static let plum = Color(rgba: 0x2B2117FF)
    static let plumDeep = Color(rgba: 0x17120DFF)
    static let plumSurface = Color(rgba: 0x30261AFF)
    static let plumLine = Color(rgba: 0x6A5638FF)
    static let blush = Color(rgba: 0xD9CCB6FF)
    static let gold = Color(rgba: 0xE8CF9AFF)
    static let goldDeep = Color(rgba: 0xB8924EFF)
    static let bonus = Color(rgba: 0xE8CF9AFF)
    static let bonusSurface = Color(rgba: 0x30261AFF)
    static let success = Color(rgba: 0x7BE3A0FF)
    static let successSurface = Color(rgba: 0x12301FFF)
    static let warnText = Color(rgba: 0xF0CF7AFF)
    static let warnSurface = Color(rgba: 0x2B2410FF)
    static let warnBorder = Color(rgba: 0x5A4A1AFF)
    static let districtSurface = Color(rgba: 0x1E1812FF)
    static let districtBorder = Color(rgba: 0x4A3A26FF)
    static let districtText = Color(rgba: 0xBFB2A0FF)
}

private typealias C = POPColor

// MARK: - Flow state

/// One run through the POP sign-up.
@Observable
final class POPFlow {
    enum Step: Hashable { case amount, address, nominee, summary }

    enum PinState: Equatable { case idle, checking, verified(String), invalid }

    enum Relationship: String, CaseIterable, Identifiable {
        case spouse = "Spouse", parent = "Parent", child = "Child", sibling = "Sibling", other = "Other"
        var id: String { rawValue }
    }

    static let minAmount = 1_000
    static let maxAmount = 34_000
    static let stepAmount = 1_000
    static let presets = [3_000, 5_000, 10_000]
    static let popularAmount = 5_000

    var path: [Step] = []

    // Plan
    var amount = POPFlow.popularAmount
    /// Day of the month instalments 2–5 fall on (1–28, so every month has it).
    var sipDay = min(Calendar.current.component(.day, from: .now), 28)

    // Address
    var pincode = ""
    var pinState: PinState = .idle
    var addressLine = ""
    var name = ProfileData.name
    let phone = ProfileData.contact

    // Nominee
    var nomineeName = ""
    var relationship: Relationship?
    /// Digits only, DDMMYYYY.
    var nomineeDOB = ""

    // Checkout
    var agreed = false
    var autopay = true
    var isLive = false
    let planID = "POP-" + String((0..<4).map { _ in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".randomElement()! }) + "-"
        + String((0..<4).map { _ in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".randomElement()! })

    /// Closes the whole flow (set by the root view).
    @ObservationIgnored var close: () -> Void = {}

    // Maths: pay five months, the sixth is on Palmonas.
    var payable: Int { amount * 5 }
    var bonus: Int { amount }
    var worth: Int { amount * 6 }

    /// The five instalments: the first is paid today, the rest on `sipDay` of each following month.
    var instalments: [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        var dates = [today]
        for k in 1...4 {
            var c = cal.dateComponents([.year, .month], from: today)
            c.month = (c.month ?? 1) + k
            c.day = sipDay
            dates.append(cal.date(from: c) ?? today)
        }
        return dates
    }

    /// The bonus month: a month after the last instalment, when the plan matures and the shop window opens.
    var maturity: Date { Calendar.current.date(byAdding: .month, value: 1, to: instalments[4]) ?? .now }
    /// Palmonas gives 60 days to redeem.
    var redeemEnd: Date { Calendar.current.date(byAdding: .day, value: 59, to: maturity) ?? .now }
    var nextInstalment: Date { instalments[1] }

    var addressReady: Bool {
        if case .verified = pinState { return !addressLine.trimmingCharacters(in: .whitespaces).isEmpty && !name.isEmpty }
        return false
    }

    var area: String { if case .verified(let a) = pinState { a } else { "" } }

    var dobValid: Bool {
        guard nomineeDOB.count == 8,
              let d = Int(nomineeDOB.prefix(2)), let m = Int(nomineeDOB.dropFirst(2).prefix(2)), let y = Int(nomineeDOB.suffix(4))
        else { return false }
        let year = Calendar.current.component(.year, from: .now)
        return (1...31).contains(d) && (1...12).contains(m) && (1900...year).contains(y)
    }

    var nomineeReady: Bool {
        nomineeName.trimmingCharacters(in: .whitespaces).count >= 2 && relationship != nil && dobValid
    }

    /// The jewellery the plan value is roughly enough for, to make the number tangible.
    var buysLike: (image: String, text: String) {
        switch worth {
        case ..<12_000: ("pop_pendant", "a 9KT gold pendant")
        case ..<30_000: ("pop_ring", "a 9KT gold ring with stones")
        case ..<90_000: ("pop_ring", "a 9KT gemstone ring and a pendant")
        default: ("pop_pendant", "a 9KT gold chain, ring and pendant set")
        }
    }

    /// Verifies a pincode as the address screen would against a pincode service.
    @MainActor
    func checkPincode() {
        guard pincode.count == 6 else { pinState = .idle; return }
        pinState = .checking
        let pin = pincode
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            guard pin == self.pincode else { return }
            withAnimation(.snappy) { self.pinState = Self.lookUp(pin) }
        }
    }

    private static func lookUp(_ pin: String) -> PinState {
        guard let first = pin.first, first != "0" else { return .invalid }
        let p3 = String(pin.prefix(3))
        return switch p3 {
        case "122": .verified("Gurugram, Haryana")
        case "110": .verified("New Delhi, Delhi")
        case "201": .verified("Noida, Uttar Pradesh")
        case "560": .verified("Bengaluru, Karnataka")
        case "400": .verified("Mumbai, Maharashtra")
        case "411": .verified("Pune, Maharashtra")
        case "500": .verified("Hyderabad, Telangana")
        case "600": .verified("Chennai, Tamil Nadu")
        case "700": .verified("Kolkata, West Bengal")
        default: .verified("India")
        }
    }

    /// Moves on from a details step, or back to the summary when it was opened from there to edit.
    func advance(from step: Step, to next: Step) {
        // Edit from the summary pushes the step on top of it; saving pops back.
        if path.last == step, path.dropLast().contains(.summary) {
            path.removeLast()
        } else {
            path.append(next)
        }
    }
}

// MARK: - Dates

enum POPDate {
    static func short(_ d: Date) -> String { d.formatted(.dateTime.day().month(.abbreviated)) }
    static func full(_ d: Date) -> String { d.formatted(.dateTime.day().month(.abbreviated).year()) }
    static func month(_ d: Date) -> String { d.formatted(.dateTime.month(.abbreviated)) }

    static func ordinal(_ n: Int) -> String {
        let suffix = switch n % 100 {
        case 11, 12, 13: "th"
        default: switch n % 10 { case 1: "st"; case 2: "nd"; case 3: "rd"; default: "th" }
        }
        return "\(n)\(suffix)"
    }
}

// MARK: - Root

/// The POP sign-up, presented full screen from Stores.
struct PalmonasPOPView: View {
    @State private var flow = POPFlow()
    @Environment(\.dismiss) private var dismiss

    /// Debug builds accept `-popStep amount|address|nominee|summary|live` to open on that step.
    init() {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-popStep"), i + 1 < args.count {
            let f = POPFlow()
            let order: [POPFlow.Step] = [.amount, .address, .nominee, .summary]
            let target = args[i + 1]
            let depth = ["amount", "address", "nominee", "summary", "live"].firstIndex(of: target) ?? 0
            if target == "live" {
                f.isLive = true
            } else {
                f.path = Array(order.prefix(depth + 1))
            }
            if depth >= 2 { f.pincode = "122003"; f.pinState = .verified("Gurugram, Haryana"); f.addressLine = "Tower B, 1402, Vatika City" }
            if depth >= 3 { f.nomineeName = "Asha Singh"; f.relationship = .parent; f.nomineeDOB = "14031968" }
            _flow = State(initialValue: f)
        }
        #endif
    }

    var body: some View {
        @Bindable var flow = flow
        ZStack {
            if flow.isLive {
                POPLiveView()
                    .transition(.opacity.combined(with: .scale(scale: 1.04)))
            } else {
                NavigationStack(path: $flow.path) {
                    POPIntroView()
                        .navigationDestination(for: POPFlow.Step.self) { step in
                            switch step {
                            case .amount: POPAmountView()
                            case .address: POPAddressView()
                            case .nominee: POPNomineeView()
                            case .summary: POPSummaryView()
                            }
                        }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.45), value: flow.isLive)
        .environment(flow)
        .tint(C.bonus)
        .onAppear { flow.close = { dismiss() } }
    }
}

// MARK: - Shared chrome

/// Back button, an optional title and "Need help?", with a four-step progress bar on the sign-up steps.
struct POPTopBar: View {
    var title: String? = nil
    /// 1–4 for Amount, Address, Nominee, Review.
    var step: Int? = nil
    var showsClose = false
    var onBack: () -> Void
    @State private var help = false

    static let steps = ["Amount", "Address", "Nominee", "Review"]

    var body: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace8) {
            HStack(spacing: R.spacingSpace8) {
                if showsClose {
                    Button(action: onBack) {
                        Image(systemName: "xmark")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(C.gold)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close")
                } else {
                    GlassIconButton(systemName: "arrow.left", label: "Back", action: onBack)
                }
                if let title {
                    Text(title)
                        .backstageText(.title3)
                        .foregroundStyle(M.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: 0)
                Button { help = true } label: {
                    Text("Need help?")
                        .backstageText(.label2)
                        .foregroundStyle(M.textPrimary)
                        .padding(.horizontal, R.spacingSpace16)
                        .frame(height: 36)
                        .overlay(Capsule().strokeBorder(M.borderIntense, lineWidth: R.stroke1Px))
                        .frame(minHeight: 44)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            if let step {
                HStack(spacing: R.spacingSpace4) {
                    ForEach(1...4, id: \.self) { i in
                        Capsule()
                            .fill(i <= step ? C.bonus : M.surfaceSecondary)
                            .frame(height: 3)
                    }
                }
                .padding(.horizontal, R.spacingSpace4)
                Text("Step \(step) of 4 · \(Self.steps[step - 1])")
                    .backstageText(.label3)
                    .foregroundStyle(M.textSecondary)
                    .padding(.horizontal, R.spacingSpace4)
            }
        }
        .padding(.horizontal, R.spacingSpace16)
        .padding(.top, R.spacingSpace8)
        .padding(.bottom, R.spacingSpace8)
        .sheet(isPresented: $help) { POPHelpSheet() }
        .accessibilityElement(children: .contain)
    }
}

/// Pinned footer for the screen's main action, over a gradient that fades the page out behind it.
struct POPDock<Content: View>: View {
    var ground: Color = M.backgroundPrimary
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: R.spacingSpace8) { content() }
            .padding(.horizontal, R.spacingSpace16)
            .padding(.top, 28)
            .padding(.bottom, R.spacingSpace8)
            .frame(maxWidth: .infinity)
            .background {
                // Fades in from clear, as the app's other docks do: no solid bar behind the button.
                LinearGradient(stops: [.init(color: ground.opacity(0), location: 0), .init(color: ground.opacity(0.94), location: 0.24),
                                       .init(color: ground, location: 1)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea(edges: .bottom)
                    .allowsHitTesting(false)
            }
    }
}

/// Small print in the dock: a lock and who stands behind the plan.
struct POPSecureLine: View {
    var text = "Offered by Palmonas · Payments secured by District"

    var body: some View {
        HStack(spacing: R.spacingSpace4) {
            Image(systemName: "lock.fill").font(.system(size: 10, weight: .semibold))
            Text(text)
        }
        .backstageText(.label3)
        .foregroundStyle(M.textSecondary)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// Amber caution or neutral info note.
struct POPNote: View {
    enum Kind { case caution, info, privacy }
    var kind: Kind = .caution
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: R.spacingSpace8) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .padding(.top, 2)
            Text(text)
                .backstageText(.body3)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(kind == .caution ? C.warnText : M.textSecondary)
        .padding(.horizontal, 14)
        .padding(.vertical, R.spacingSpace12)
        .background(kind == .caution ? C.warnSurface : M.surfacePrimary, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner12))
        .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner12)
            .strokeBorder(kind == .caution ? C.warnBorder : M.borderSubtle, lineWidth: R.stroke1Px))
        .accessibilityElement(children: .combine)
    }

    private var icon: String {
        switch kind {
        case .caution: "exclamationmark.triangle.fill"
        case .info: "info.circle.fill"
        case .privacy: "lock.shield.fill"
        }
    }
}

/// "PALMONAS × district" partner lockup.
struct POPPartnerLockup: View {
    var height: CGFloat = 11

    var body: some View {
        HStack(spacing: R.spacingSpace8) {
            Image("palmonas_wordmark")
                .resizable()
                .renderingMode(.template)
                .scaledToFit()
                .frame(height: height)
            Text("×").font(.system(size: height + 2, weight: .light))
            Text("district").font(.custom("BeVietnamPro-Bold", size: height + 5))
        }
        .foregroundStyle(.white.opacity(0.92))
        .accessibilityElement()
        .accessibilityLabel("Palmonas and District")
    }
}

/// A grey hairline-ruled card.
private struct POPCard<Content: View>: View {
    var padding: CGFloat = R.spacingSpace16
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(M.surfacePrimary, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16))
            .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16).strokeBorder(M.borderSubtle, lineWidth: R.stroke1Px))
    }
}

// MARK: - 1 · Intro

/// The landing. Everything the wireframe carries, in its order (the scheme, its numbers, how it works, why District, things
/// to note, T&Cs), plus what earns trust: the month-by-month steps, how the money is protected,
/// and answers.
///
/// Type uses the five `POPFont` styles only. Every section opens with a `POPSectionHeader`. Depth comes from lit surfaces
/// (`popSurface`), pools of ambient light behind the sections and film grain over the page.
struct POPIntroView: View {
    @Environment(POPFlow.self) private var flow
    @State private var scrolled = false
    @State private var terms = false
    @State private var help = false
    @State private var openFAQ: String? = "When can I shop?"

    private static let space = "popIntro"

    var body: some View {
        ScrollView {
            page
        }
        .coordinateSpace(name: Self.space)
        .scrollIndicators(.hidden)
        #if DEBUG
        // `-popIntroBottom` opens the landing scrolled to the end, `-popIntroAnchor <0…1>` part of the way down.
        .defaultScrollAnchor(Self.debugAnchor)
        #endif
        .ignoresSafeArea(edges: .top)
        .background(M.backgroundPrimary.ignoresSafeArea())
        .overlay(alignment: .top) {
            POPTopBar(showsClose: true) { flow.close() }
                .background {
                    if scrolled {
                        Rectangle().fill(.ultraThinMaterial)
                            .overlay(M.backgroundPrimary.opacity(0.6))
                            .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.08)).frame(height: R.stroke1Px) }
                            .ignoresSafeArea(edges: .top)
                            .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.2), value: scrolled)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { dock }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $terms) { POPTermsSheet() }
        .sheet(isPresented: $help) { POPHelpSheet() }
        #if DEBUG
        .task {
            try? await Task.sleep(for: .milliseconds(600))
            renderSnapshot()
        }
        #endif
    }

    /// The scrolling page: the hero on dark satin, then the sections on District's primary black.
    private var page: some View {
        VStack(spacing: 0) {
            hero
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Self.space)).minY } action: { y in
                    let s = y < -16
                    if s != scrolled { scrolled = s }
                }
            VStack(spacing: 56) {
                howItWorks
                protection
                thingsToNote
                answers
            }
            .frame(maxWidth: 540)
            .padding(.horizontal, R.spacingSpace16)
            .padding(.top, 48)
            .padding(.bottom, 40)
        }
        .frame(maxWidth: .infinity)
        .background(alignment: .top) { satinBackdrop }
    }

    private var dock: some View {
        POPDock(ground: M.backgroundPrimary) {
            Button { flow.path.append(.amount) } label: {
                Text("Start saving").frame(maxWidth: .infinity)
            }
            .buttonStyle(POPGoldButtonStyle(finish: .minted))
        }
    }

    #if DEBUG
    /// `-popSnapshot <name>` renders the whole landing, top bar to dock, into Documents/<name>.png, for design review.
    @MainActor private func renderSnapshot() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-popSnapshot"), i + 1 < args.count else { return }
        let width: CGFloat = 402
        let sheet = VStack(spacing: 0) {
            page
            dock
        }
        .overlay(alignment: .top) { POPTopBar(showsClose: true) {}.padding(.top, 62) }
        .frame(width: width)
        .fixedSize(horizontal: false, vertical: true)
        .background(M.backgroundPrimary)
        .environment(flow)
        .environment(\.colorScheme, .dark)
        // Measure the page first, then render it at exactly that height.
        let fitting = UIHostingController(rootView: sheet).sizeThatFits(in: CGSize(width: width, height: 20_000))
        print("POP snapshot size:", fitting)
        let renderer = ImageRenderer(content: sheet.frame(height: fitting.height))
        renderer.proposedSize = ProposedViewSize(width: width, height: fitting.height)
        // Renders past about 8k pixels fail, so use the highest scale that fits.
        renderer.scale = min(3, 8000 / fitting.height)
        guard let data = renderer.uiImage?.pngData() else { print("POP snapshot failed"); return }
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(args[i + 1] + ".png")
        try? data.write(to: url)
        print("POP snapshot:", url.path)
    }
    #endif

    #if DEBUG
    private static var debugAnchor: UnitPoint {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-popIntroBottom") { return .bottom }
        if let i = args.firstIndex(of: "-popIntroAnchor"), i + 1 < args.count, let y = Double(args[i + 1]) { return UnitPoint(x: 0.5, y: y) }
        return .top
    }
    #endif

    // MARK: Backdrop

    /// Dark satin behind the hero, fading into District's primary black.
    private var satinBackdrop: some View {
        Image("pop_satin")
            .resizable()
            .aspectRatio(375.0 / 714.0, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .overlay {
                LinearGradient(stops: [.init(color: M.backgroundPrimary.opacity(0), location: 0.45),
                                       .init(color: M.backgroundPrimary.opacity(0.85), location: 0.8),
                                       .init(color: M.backgroundPrimary, location: 1)], startPoint: .top, endPoint: .bottom)
            }
            .accessibilityHidden(true)
    }

    // MARK: Hero

    /// Centred: wordmark, eyebrow, the promise, one line on what it's for, and three numbers on glass.
    private var hero: some View {
        VStack(spacing: 0) {
            Image("palmonas_wordmark")
                .resizable()
                .renderingMode(.template)
                .scaledToFit()
                .frame(height: 13)
                .foregroundStyle(Color(rgba: 0xF5F0E6FF))
                .accessibilityLabel("Palmonas")
            Text("POP  ·  MONTHLY GOLD SIP")
                .font(POPFont.caption)
                .tracking(2.4)
                .foregroundStyle(C.gold)
                .padding(.top, 14)

            Text("Pay for 5 months.\nThe \(Text("6th").foregroundStyle(C.gold)) is on us.")
                .font(POPFont.display)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 28)

            Text("Save a fixed amount monthly.\nSpend it all on Palmonas 9KT gold.")
                .font(POPFont.body)
                .foregroundStyle(M.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.top, 12)

            stats.padding(.top, 28)
        }
        .frame(maxWidth: 540)
        .padding(.horizontal, R.spacingSpace24)
        .padding(.top, 116)
        .frame(maxWidth: .infinity)
    }

    private var stats: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return HStack(spacing: 0) {
            stat("3,00,000+", "enrolled")
            divider
            stat("70+", "stores")
            divider
            stat("Secured", "by Palmonas")
        }
        .padding(.vertical, 14)
        .background(.ultraThinMaterial, in: shape)
        .background(Color.white.opacity(0.06), in: shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.14), lineWidth: R.stroke1Px))
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.custom("BeVietnamPro-SemiBold", size: 15, relativeTo: .subheadline)).foregroundStyle(M.textPrimary)
            Text(label).font(.custom("BeVietnamPro-Regular", size: 11, relativeTo: .caption)).foregroundStyle(M.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.14)).frame(width: R.stroke1Px, height: 28)
    }

    // MARK: How it works

    /// The maths as a picture, at an amount the reader picks: savings grow month by month, then Palmonas tops up the sixth
    /// bar. The chips set the plan's amount, so the next step opens on it.
    private var howItWorks: some View {
        let a = flow.amount
        return VStack(spacing: 20) {
            POPSectionHeader(eyebrow: "How it works", title: "Your amount, plus a free month")
            VStack(alignment: .leading, spacing: 0) {
                Text("Try a monthly amount")
                    .font(POPFont.caption)
                    .foregroundStyle(M.textSecondary)
                    .padding(.top, 18)
                amountChips.padding(.top, 10)
                savingsChart(a).padding(.top, 24)
                HStack(spacing: R.spacingSpace16) {
                    legend(Color(rgba: 0xEDE6DAFF), "You pay \(rupees(a)) × 5", M.textSecondary)
                    legend(C.gold, "Palmonas adds \(rupees(a))", C.gold)
                }
                .padding(.top, 16)
                .padding(.bottom, 8)
                ForEach(Array(Self.steps.enumerated()), id: \.offset) { _, s in
                    hairline
                    HStack(spacing: R.spacingSpace12) {
                        Text(s.when).font(POPFont.caption).tracking(1.2).foregroundStyle(C.gold).frame(width: 84, alignment: .leading)
                        Text(s.what).font(POPFont.emphasis).foregroundStyle(M.textPrimary)
                            .lineLimit(1).minimumScaleFactor(0.85)
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 48)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 4)
            .popSurface(radius: 24, rim: C.gold)
            Text("Pick any amount from \(rupees(POPFlow.minAmount)) to \(rupees(POPFlow.maxAmount)) a month.")
                .font(POPFont.caption)
                .foregroundStyle(M.textTertiary)
        }
    }

    private static let chipAmounts = [1_000, 3_000, 5_000, 10_000]

    private var amountChips: some View {
        HStack(spacing: 8) {
            ForEach(Self.chipAmounts, id: \.self) { v in
                let on = flow.amount == v
                Button {
                    withAnimation(.snappy(duration: 0.3)) { flow.amount = v }
                } label: {
                    Text(rupees(v))
                        .font(.custom(on ? "BeVietnamPro-SemiBold" : "BeVietnamPro-Medium", size: 13, relativeTo: .footnote))
                        .foregroundStyle(on ? Color(rgba: 0x1A1408FF) : M.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(on ? AnyShapeStyle(C.gold) : AnyShapeStyle(Color.white.opacity(0.06)), in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.white.opacity(on ? 0 : 0.12), lineWidth: R.stroke1Px))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(rupees(v)) a month")
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private static let steps: [(when: String, what: String)] = [
        ("MONTHS 1–5", "Pay your amount monthly"),
        ("MONTH 6", "Palmonas adds a month, free"),
        ("IN 60 DAYS", "Shop with the full total"),
    ]

    /// Six bars of running savings. The sixth carries a gold cap: Palmonas's free month.
    private func savingsChart(_ a: Int) -> some View {
        let unit: CGFloat = 20
        let ivory = Color(rgba: 0xEDE6DAFF)
        let gold = LinearGradient(colors: [Color(rgba: 0xFFF1CCFF), C.gold, C.goldDeep], startPoint: .top, endPoint: .bottom)
        return HStack(alignment: .bottom, spacing: 10) {
            ForEach(1...6, id: \.self) { m in
                let paid = CGFloat(min(m, 5))
                VStack(spacing: 6) {
                    if m == 5 {
                        Text(rupees(a * 5)).font(POPFont.caption).foregroundStyle(M.textSecondary).fixedSize().contentTransition(.numericText())
                    } else if m == 6 {
                        HStack(spacing: 2) {
                            Text(rupees(a * 6)).font(POPFont.caption).fontWeight(.semibold).foregroundStyle(C.gold).fixedSize().contentTransition(.numericText())
                            Image(systemName: "sparkle").font(.system(size: 9, weight: .bold)).foregroundStyle(C.gold)
                        }
                    }
                    VStack(spacing: 0) {
                        if m == 6 {
                            UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6, style: .continuous)
                                .fill(gold)
                                .frame(height: unit)
                                .shadow(color: C.gold.opacity(0.5), radius: 8)
                        }
                        UnevenRoundedRectangle(topLeadingRadius: m == 6 ? 0 : 6, bottomLeadingRadius: 6, bottomTrailingRadius: 6,
                                               topTrailingRadius: m == 6 ? 0 : 6, style: .continuous)
                            .fill(ivory.opacity(0.3 + 0.12 * Double(paid)))
                            .frame(height: unit * paid)
                    }
                    Text("M\(m)").font(POPFont.caption).foregroundStyle(m == 6 ? C.gold : M.textTertiary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel("You save \(rupees(a * 5)) over 5 months. Palmonas adds \(rupees(a)), so you shop for \(rupees(a * 6)).")
    }

    private func legend(_ dot: Color, _ text: String, _ ink: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(dot).frame(width: 6, height: 6)
            Text(text).font(POPFont.caption).foregroundStyle(ink)
        }
    }

    // MARK: Protection

    private var protection: some View {
        VStack(spacing: 20) {
            POPSectionHeader(eyebrow: "Why it's safe", title: "Simple and safe")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                trustTile("checkmark.shield", "Held by Palmonas")
                trustTile("checkmark.seal", "BIS hallmarked")
                trustTile("indianrupeesign", "No joining fee")
                trustTile("receipt", "Monthly receipts")
            }
            HStack(spacing: 6) {
                Image(systemName: "lock.fill").font(.system(size: 10, weight: .semibold))
                Text("UPI, cards and net banking, secured by District")
            }
            .font(POPFont.caption)
            .foregroundStyle(M.textSecondary)
            .accessibilityElement(children: .combine)
        }
    }

    private func trustTile(_ icon: String, _ title: String) -> some View {
        HStack(spacing: 10) {
            POPGoldIcon(systemName: icon, size: 16, weight: .semibold).frame(width: 20)
            Text(title).font(.custom("BeVietnamPro-Medium", size: 14, relativeTo: .subheadline)).foregroundStyle(M.textPrimary)
                .lineLimit(1).minimumScaleFactor(0.85)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(height: 52)
        .popSurface(radius: 14)
        .accessibilityElement(children: .combine)
    }

    // MARK: Rules

    private var thingsToNote: some View {
        VStack(spacing: 20) {
            POPSectionHeader(eyebrow: "Good to know", title: "3 simple rules")
            VStack(spacing: 0) {
                noteRow("arrow.uturn.backward", "Savings buy jewellery, not cash")
                hairline
                noteRow("pencil.slash", "Your monthly amount stays fixed")
                hairline
                noteRow("hourglass", "Shop within 60 days of month 6")
                hairline
                Button { terms = true } label: {
                    HStack {
                        Text("Read the full terms").font(.custom("BeVietnamPro-Medium", size: 13, relativeTo: .footnote))
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(C.gold)
                    .frame(height: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, R.spacingSpace16)
            .popSurface()
        }
    }

    private var hairline: some View {
        Rectangle().fill(Color.white.opacity(0.07)).frame(height: R.stroke1Px)
    }

    private func noteRow(_ icon: String, _ text: String) -> some View {
        HStack(spacing: R.spacingSpace12) {
            POPGoldIcon(systemName: icon, size: 16, weight: .semibold).frame(width: 22)
            Text(text).font(.custom("BeVietnamPro-Medium", size: 15, relativeTo: .subheadline)).foregroundStyle(M.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(minHeight: 52)
        .accessibilityElement(children: .combine)
    }

    // MARK: Answers

    private var answers: some View {
        VStack(spacing: 20) {
            POPSectionHeader(eyebrow: "FAQs", title: "Quick answers")
            VStack(spacing: 0) {
                ForEach(Array(POPFAQ.landing.enumerated()), id: \.element.q) { i, f in
                    if i > 0 { hairline }
                    POPFAQRow(faq: f, open: openFAQ == f.q, usesGoldIcon: true) {
                        withAnimation(.snappy(duration: 0.25)) { openFAQ = openFAQ == f.q ? nil : f.q }
                    }
                }
            }
            .padding(.horizontal, R.spacingSpace16)
            .popSurface()

            Button { help = true } label: {
                HStack(spacing: 6) {
                    Image(systemName: "message").font(.system(size: 12, weight: .medium)).foregroundStyle(M.textSecondary)
                    Text("Still unsure?").foregroundStyle(M.textSecondary)
                    Text("Chat with us").fontWeight(.semibold).foregroundStyle(C.gold)
                }
                .font(.custom("BeVietnamPro-Regular", size: 13, relativeTo: .footnote))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}

private struct POPGoldIcon: View {
    let systemName: String
    let size: CGFloat
    var weight: Font.Weight = .heavy

    private static let face = LinearGradient(
        stops: [
            .init(color: Color(rgba: 0xFFF4D0FF), location: 0),
            .init(color: C.gold, location: 0.24),
            .init(color: Color(rgba: 0xFFE7ACFF), location: 0.46),
            .init(color: Color(rgba: 0xD19C46FF), location: 0.78),
            .init(color: C.gold, location: 1)
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    private static let edge = LinearGradient(
        colors: [C.goldDeep, Color(rgba: 0x785224FF)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    var body: some View {
        let glyph = Image(systemName: systemName)
            .symbolRenderingMode(.monochrome)
            .font(.system(size: size, weight: weight))

        glyph
            .foregroundStyle(Self.face)
            .background {
                glyph
                    .foregroundStyle(Self.edge)
                    .offset(x: size * 0.035, y: size * 0.06)
            }
            .accessibilityHidden(true)
    }
}

/// A horizontal line, for dashed rules.
struct POPHLine: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.minX, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}

// MARK: - Six-month strip

/// Five paid months and the free sixth, as columns: makes "5 + 1" visible at a glance.
struct POPMonthStrip: View {
    let amount: Int
    /// Month names under the columns (the amount step), instead of M1–M6.
    var months: [String]? = nil
    var compact = true

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(0..<6, id: \.self) { i in
                let free = i == 5
                VStack(spacing: 6) {
                    Text(free ? "FREE" : short(amount))
                        .font(.custom("BeVietnamPro-SemiBold", size: 11))
                        .foregroundStyle(free ? C.plumDeep : M.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .contentTransition(.numericText())
                        .frame(maxWidth: .infinity)
                        .frame(height: compact ? 44 : 52)
                        .background {
                            if free {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(LinearGradient(colors: [C.gold, C.goldDeep], startPoint: .top, endPoint: .bottom))
                                    .shadow(color: C.gold.opacity(0.35), radius: 10)
                            } else {
                                RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.08))
                                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.white.opacity(0.1), lineWidth: 1))
                            }
                        }
                        .overlay(alignment: .topTrailing) {
                            if free {
                                Image(systemName: "sparkle")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .offset(x: 3, y: -5)
                            }
                        }
                    Text(months?[i] ?? "M\(i + 1)")
                        .backstageText(.label3)
                        .foregroundStyle(free ? C.gold : M.textSecondary)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Five monthly payments of \(rupees(amount)), then a sixth month free")
    }

    private func short(_ v: Int) -> String {
        v % 1000 == 0 ? "₹\(v / 1000)k" : rupees(v)
    }
}

// MARK: - 2 · Amount

struct POPAmountView: View {
    @Environment(POPFlow.self) private var flow
    @State private var picking = false

    var body: some View {
        @Bindable var flow = flow
        ScrollView {
            VStack(spacing: 32) {
                header
                slider
                presets
                VStack(spacing: R.spacingSpace12) {
                    dateChip
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill").font(.system(size: 10, weight: .semibold))
                        Text("You can't change this amount once you start")
                    }
                    .font(POPFont.caption)
                    .foregroundStyle(M.textSecondary)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, R.spacingSpace16)
            .padding(.bottom, R.spacingSpace24)
        }
        .scrollIndicators(.hidden)
        .background(alignment: .top) {
            LinearGradient(stops: [.init(color: C.plum, location: 0), .init(color: C.plumDeep, location: 0.5), .init(color: M.backgroundPrimary, location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 460)
                .ignoresSafeArea(edges: .top)
        }
        .background(M.backgroundPrimary.ignoresSafeArea())
        .safeAreaInset(edge: .top, spacing: 0) {
            POPTopBar(step: 1) { flow.path.removeLast() }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            POPDock {
                Button { flow.advance(from: .amount, to: .address) } label: {
                    Text("Continue").frame(maxWidth: .infinity)
                }
                .buttonStyle(POPGoldButtonStyle())
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $picking) {
            POPDateSheet(day: $flow.sipDay)
                .presentationDetents([.height(500)])
                .presentationDragIndicator(.visible)
                .presentationBackground(M.backgroundSecondary)
        }
        .sensoryFeedback(.selection, trigger: flow.amount)
        .animation(.snappy(duration: 0.3), value: flow.amount)
        #if DEBUG
        // `-popCoinDemo` nudges the amount up a few times, to preview the coin burst.
        .task {
            guard ProcessInfo.processInfo.arguments.contains("-popCoinDemo") else { return }
            try? await Task.sleep(for: .seconds(1.5))
            for i in 0..<60 {
                flow.amount += (i / 10).isMultiple(of: 2) ? POPFlow.stepAmount : -POPFlow.stepAmount
                try? await Task.sleep(for: .milliseconds(140))
            }
        }
        #endif
    }

    /// The question, then the one number on the screen: the monthly amount.
    private var header: some View {
        VStack(spacing: R.spacingSpace8) {
            POPPageTitle(title: "How much will you save each month?")
                .padding(.bottom, 20)
            Text(rupees(flow.amount))
                .font(POPFont.amount)
                .foregroundStyle(C.gold)
                .contentTransition(.numericText(value: Double(flow.amount)))
                // A quick bump and a gold glow each time the amount changes.
                .keyframeAnimator(initialValue: 0.0, trigger: flow.amount) { content, pulse in
                    content
                        .scaleEffect(1 + 0.06 * pulse)
                        .shadow(color: C.gold.opacity(0.75 * pulse), radius: 22 * pulse)
                } keyframes: { _ in
                    SpringKeyframe(1, duration: 0.12, spring: .snappy)
                    CubicKeyframe(0, duration: 0.45)
                }
                .overlay { POPCoinBurst(trigger: flow.amount) }
                .accessibilityLabel("Monthly amount \(rupees(flow.amount))")
            Text("a month, for 5 months")
                .font(POPFont.body)
                .foregroundStyle(M.textSecondary)
        }
        .padding(.top, R.spacingSpace8)
    }

    private var dateChip: some View {
        Button { picking = true } label: {
            HStack(spacing: 6) {
                Image(systemName: "calendar.badge.clock").font(.system(size: 13))
                Text("Monthly SIP on every ").foregroundStyle(M.textSecondary)
                    + Text(POPDate.ordinal(flow.sipDay)).foregroundStyle(M.textPrimary).bold().underline()
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .bold))
            }
            .backstageText(.body3)
            .foregroundStyle(M.textPrimary)
            .padding(.horizontal, R.spacingSpace16)
            .frame(height: 40)
            .background(M.surfacePrimary, in: Capsule())
            .overlay(Capsule().strokeBorder(M.borderModerate, lineWidth: R.stroke1Px))
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Monthly SIP date, the \(POPDate.ordinal(flow.sipDay))")
        .accessibilityHint("Changes the date")
    }

    private var slider: some View {
        @Bindable var flow = flow
        return VStack(spacing: 6) {
            Slider(value: Binding(get: { Double(flow.amount) }, set: { flow.amount = Int($0) }),
                   in: Double(POPFlow.minAmount)...Double(POPFlow.maxAmount), step: Double(POPFlow.stepAmount))
                .tint(C.bonus)
                .accessibilityLabel("Monthly amount")
                .accessibilityValue(rupees(flow.amount))
            HStack {
                Text(rupees(POPFlow.minAmount))
                Spacer()
                Text(rupees(POPFlow.maxAmount))
            }
            .backstageText(.label3)
            .foregroundStyle(M.textSecondary)
            .accessibilityHidden(true)
        }
    }

    private var presets: some View {
        HStack(spacing: 10) {
            ForEach(POPFlow.presets, id: \.self) { p in
                let on = flow.amount == p
                Button { flow.amount = p } label: {
                    Text(rupees(p))
                        .backstageText(on ? .label1 : .body2)
                        .foregroundStyle(M.textPrimary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(on ? C.bonusSurface : M.surfacePrimary, in: Capsule())
                        .overlay(Capsule().strokeBorder(on ? C.bonus : M.borderModerate, lineWidth: on ? 2 : 1))
                        .overlay(alignment: .top) {
                            if p == POPFlow.popularAmount {
                                Text("POPULAR")
                                    .font(.custom("BeVietnamPro-Bold", size: 9))
                                    .tracking(0.8)
                                    .foregroundStyle(C.plumDeep)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(C.gold, in: Capsule())
                                    .offset(y: -8)
                            }
                        }
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(rupees(p) + (p == POPFlow.popularAmount ? ", most popular" : ""))
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.top, R.spacingSpace4)
    }
}

// MARK: - Coin burst

/// Gold coins that pop out of the amount and float up as it changes. Throttled so a fast slider drag
/// releases a steady stream, not a flood.
struct POPCoinBurst: View {
    let trigger: Int
    @State private var coins: [Coin] = []
    @State private var last = Date.distantPast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    struct Coin: Identifiable {
        let id = UUID()
        let x: CGFloat
        let drift: CGFloat
        let spin: Double
        let size: CGFloat
    }

    var body: some View {
        ZStack {
            ForEach(coins) { c in
                POPCoinView(coin: c)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: trigger) {
            guard !reduceMotion, Date.now.timeIntervalSince(last) > 0.08, coins.count < 8 else { return }
            last = .now
            let c = Coin(x: .random(in: -90...90), drift: .random(in: -24...24), spin: .random(in: -200...200), size: .random(in: 18...26))
            coins.append(c)
            Task {
                try? await Task.sleep(for: .milliseconds(950))
                coins.removeAll { $0.id == c.id }
            }
        }
    }
}

private struct POPCoinView: View {
    let coin: POPCoinBurst.Coin
    @State private var launched = false

    private struct Fly {
        var y: CGFloat = 6
        var scale: CGFloat = 0.3
        var opacity: Double = 0
        var spin: Double = 0
        var glow: CGFloat = 2
    }

    var body: some View {
        face
            .keyframeAnimator(initialValue: Fly(), trigger: launched) { content, f in
                content
                    .shadow(color: C.gold.opacity(0.85), radius: f.glow)
                    .rotation3DEffect(.degrees(f.spin), axis: (x: 0, y: 1, z: 0))
                    .scaleEffect(f.scale)
                    .offset(x: coin.x + coin.drift * (-f.y / 56), y: f.y)
                    .opacity(f.opacity)
            } keyframes: { _ in
                KeyframeTrack(\.y) { CubicKeyframe(-56, duration: 0.9) }
                KeyframeTrack(\.scale) {
                    SpringKeyframe(1.15, duration: 0.18, spring: .bouncy)
                    CubicKeyframe(0.9, duration: 0.72)
                }
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(1, duration: 0.08)
                    LinearKeyframe(1, duration: 0.37)
                    LinearKeyframe(0, duration: 0.45)
                }
                KeyframeTrack(\.spin) { CubicKeyframe(coin.spin, duration: 0.9) }
                KeyframeTrack(\.glow) {
                    LinearKeyframe(12, duration: 0.2)
                    LinearKeyframe(4, duration: 0.7)
                }
            }
            .onAppear { launched = true }
    }

    private var face: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Color(rgba: 0xFFF4D0FF), C.gold, Color(rgba: 0xD19C46FF)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().strokeBorder(Color(rgba: 0x9A7235FF).opacity(0.7), lineWidth: coin.size * 0.07)
                .padding(coin.size * 0.12)
            Text("₹")
                .font(.system(size: coin.size * 0.5, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(rgba: 0x8A6428FF))
            // Specular glint.
            Circle().fill(.white.opacity(0.7)).frame(width: coin.size * 0.22)
                .offset(x: -coin.size * 0.2, y: -coin.size * 0.2).blur(radius: 1)
        }
        .frame(width: coin.size, height: coin.size)
    }
}

// MARK: - Date sheet

/// Picks the SIP day (1–28) and shows when the next instalment lands.
struct POPDateSheet: View {
    @Binding var day: Int
    @State private var draft = 1
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace16) {
            VStack(alignment: .leading, spacing: R.spacingSpace4) {
                Text("Pick your SIP date").backstageText(.title2).foregroundStyle(M.textPrimary)
                Text("Choose a day just after payday. Your first instalment is paid today.")
                    .backstageText(.body3).foregroundStyle(M.textSecondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(1...28, id: \.self) { d in
                    let on = d == draft
                    Button { draft = d } label: {
                        Text("\(d)")
                            .backstageText(on ? .label1 : .body2)
                            .foregroundStyle(on ? M.textInverse : M.textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(on ? M.buttonPrimaryBackground : M.surfacePrimary, in: Circle())
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(POPDate.ordinal(d))
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .sensoryFeedback(.selection, trigger: draft)
            HStack(spacing: R.spacingSpace8) {
                Image(systemName: "arrow.right.circle.fill").foregroundStyle(C.bonus)
                Text("Next instalment on ") + Text(POPDate.full(next)).bold()
            }
            .backstageText(.body3)
            .foregroundStyle(M.textPrimary)
            Button { day = draft; dismiss() } label: {
                Text("Set \(POPDate.ordinal(draft)) of every month").frame(maxWidth: .infinity)
            }
            .buttonStyle(POPGoldButtonStyle())
        }
        .padding(R.spacingSpace20)
        .padding(.top, R.spacingSpace8)
        .onAppear { draft = day }
    }

    private var next: Date {
        var c = Calendar.current.dateComponents([.year, .month], from: .now)
        c.month = (c.month ?? 1) + 1
        c.day = draft
        return Calendar.current.date(from: c) ?? .now
    }
}

// MARK: - FAQs, help and terms

struct POPFAQ {
    let q: String
    let a: String

    static let popular: [POPFAQ] = [
        POPFAQ(q: "How much do I need to start?",
               a: "₹1,000 a month. You can pick any amount in steps of ₹1,000. You choose it once, when you start."),
        POPFAQ(q: "When can I buy my jewellery?",
               a: "After your 5 payments, Palmonas adds the 6th month. Then you have 60 days to shop, at a store or online."),
        POPFAQ(q: "What is 9KT gold?",
               a: "9KT gold is 37.5% pure gold mixed with other metals, which makes it strong for everyday wear. Every piece is BIS hallmarked."),
    ]

    /// The four the landing shows, answered in a line or two.
    static let landing: [POPFAQ] = [
        POPFAQ(q: "When can I shop?",
               a: "After your 5th payment, Palmonas adds month 6. You then have 60 days to shop, in store or online."),
        POPFAQ(q: "What if I miss a payment?",
               a: "We remind you before each due date. Pay all 5 on time to get the free 6th month."),
        POPFAQ(q: "What is 9KT gold?",
               a: "37.5% pure gold, alloyed to be strong for everyday wear. Every piece is BIS hallmarked."),
        POPFAQ(q: "Can I get my money back?",
               a: "No. Your savings can only buy Palmonas jewellery, not be taken out as cash."),
    ]

    static let all: [POPFAQ] = popular + [
        POPFAQ(q: "What if I miss a payment?",
               a: "We remind you before every due date. If you pay late, your money stays safe, but you only get the free 6th month if all 5 payments are on time."),
        POPFAQ(q: "Can I start more than one plan?",
               a: "Yes. Each plan has its own payment date, and you can see them all in Profile › Programs."),
        POPFAQ(q: "Can I get my money back?",
               a: "No. Your savings can only be used to buy Palmonas jewellery. They can't be taken out as cash."),
    ]
}

struct POPFAQRow: View {
    let faq: POPFAQ
    let open: Bool
    var usesGoldIcon = false
    let toggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace8) {
            Button(action: toggle) {
                HStack(alignment: .top) {
                    Text(faq.q).font(POPFont.emphasis).foregroundStyle(M.textPrimary).multilineTextAlignment(.leading)
                    Spacer(minLength: R.spacingSpace8)
                    Group {
                        if usesGoldIcon {
                            POPGoldIcon(systemName: "chevron.down", size: 12, weight: .bold)
                        } else {
                            Image(systemName: "chevron.down")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(M.iconSecondary)
                        }
                    }
                    .rotationEffect(.degrees(open ? 180 : 0))
                    .padding(.top, 4)
                }
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(open ? .isSelected : [])
            if open {
                Text(faq.a)
                    .font(POPFont.body)
                    .foregroundStyle(M.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 14)
                    .padding(.top, -6)
                    .transition(.opacity)
            }
        }
        .clipped()
    }
}

struct POPHelpSheet: View {
    @State private var open: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: R.spacingSpace20) {
                HStack {
                    Text("Need help?").backstageText(.title2).foregroundStyle(M.textPrimary)
                    Spacer()
                    SheetCircleButton(systemName: "xmark", label: "Close") { dismiss() }
                }
                VStack(spacing: R.spacingSpace8) {
                    contactRow("bubble.left.and.text.bubble.right.fill", "Chat with District support", "Usually replies in 2 minutes")
                    contactRow("phone.fill", "Call Palmonas", "9 am to 9 pm, every day")
                }
                Text("COMMON QUESTIONS")
                    .font(.custom("BeVietnamPro-SemiBold", size: 12))
                    .tracking(2)
                    .foregroundStyle(M.textSecondary)
                VStack(spacing: 0) {
                    ForEach(Array(POPFAQ.all.enumerated()), id: \.element.q) { i, f in
                        if i > 0 { Rectangle().fill(M.borderSubtle).frame(height: R.stroke1Px) }
                        POPFAQRow(faq: f, open: open == f.q) {
                            withAnimation(.snappy(duration: 0.25)) { open = open == f.q ? nil : f.q }
                        }
                    }
                }
                .padding(.horizontal, R.spacingSpace16)
                .background(M.surfacePrimary, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16))
            }
            .padding(R.spacingSpace20)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(M.backgroundSecondary)
    }

    private func contactRow(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: R.spacingSpace12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(C.bonus)
                .frame(width: 40, height: 40)
                .background(C.bonusSurface, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).backstageText(.label1).foregroundStyle(M.textPrimary)
                Text(detail).backstageText(.body3).foregroundStyle(M.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(M.iconTertiary)
        }
        .padding(R.spacingSpace12)
        .background(M.surfacePrimary, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

struct POPTermsSheet: View {
    @Environment(\.dismiss) private var dismiss

    private static let terms = [
        "You pay the same amount for 5 months on the date you choose. Palmonas adds one month's amount as a bonus.",
        "The plan value can only be used on Palmonas 9KT gold jewellery, in store or online.",
        "Redeem within 60 days after the plan ends. After that, the bonus no longer applies.",
        "All 5 instalments must be paid on time for the bonus.",
        "The SIP amount can't be changed or paused after setup.",
        "Plan money is non-refundable and can't be withdrawn as cash.",
        "Your plan is held by Palmonas. District collects payments and shows your plan in one place.",
        "You must be 18 or older and an Indian resident.",
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: R.spacingSpace16) {
                HStack {
                    Text("Terms and conditions").backstageText(.title2).foregroundStyle(M.textPrimary)
                    Spacer()
                    SheetCircleButton(systemName: "xmark", label: "Close") { dismiss() }
                }
                Text("The short version. The full T&Cs from Palmonas apply.")
                    .backstageText(.body3).foregroundStyle(M.textSecondary)
                ForEach(Array(Self.terms.enumerated()), id: \.offset) { i, t in
                    HStack(alignment: .top, spacing: R.spacingSpace12) {
                        Text("\(i + 1)")
                            .backstageText(.label2)
                            .foregroundStyle(C.plumDeep)
                            .frame(width: 22, height: 22)
                            .background(C.gold, in: Circle())
                        Text(t).backstageText(.body2).foregroundStyle(M.textPrimary).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(R.spacingSpace20)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(M.backgroundSecondary)
    }
}

#Preview {
    PalmonasPOPView().preferredColorScheme(.dark)
}
