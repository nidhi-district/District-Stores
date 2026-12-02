import SwiftUI

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive
private typealias C = CometPalette

/// Screen 2: pick a pair (single choice), a store, and a size if the booking captures one, then reserve for ₹799.
/// The refund rule sits right above the button, before any payment.
struct CometProductView: View {
    @Environment(CometDropStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var page: Int? = 0
    @State private var showsSizeChart = false
    @State private var trackedView = false

    var body: some View {
        @Bindable var store = store
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                carousel
                VStack(alignment: .leading, spacing: R.spacingSpace32) {
                    titleBlock
                    if let booking = store.booking { bookedNotice(booking) }
                    paymentNotice
                    preferences
                    stores
                    if store.needsSize { sizes }
                }
                .padding(.horizontal, R.spacingSpace20)
                .padding(.top, R.spacingSpace24)
                .padding(.bottom, R.spacingSpace24)
                .frame(maxWidth: 640, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
        .scrollIndicators(.hidden)
        .modifier(CometDebugAnchor())
        .ignoresSafeArea(edges: .top)
        .background(C.ink.ignoresSafeArea())
        .cometStatusScrim()
        .overlay(alignment: .topLeading) {
            GlassIconButton(systemName: "arrow.left", label: CometUI.back) { dismiss() }
                .padding(.horizontal, R.spacingSpace16)
                .padding(.top, R.spacingSpace4)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { dock }
        .sheet(item: $store.activeHold, onDismiss: nil) { hold in
            CometPaySheet(hold: hold)
                .onDisappear { store.paymentSheetDismissed(hold) }
        }
        .sheet(isPresented: $showsSizeChart) { CometSizeChartSheet() }
        .onAppear(perform: trackView)
        .onChange(of: store.loadState) { trackView() }
    }

    private func trackView() {
        guard !trackedView, let phase = store.currentPhase else { return }
        trackedView = true
        CometAnalytics.track(.pageView(screen: "product", phase: phase, source: "landing"))
    }

    // MARK: Carousel

    private var carousel: some View {
        let images = store.config.carouselImages
        return ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(Array(images.enumerated()), id: \.offset) { i, name in
                    CometImage(name: name, maxPixel: 1400)
                        .aspectRatio(3114.0 / 3892.0, contentMode: .fit)
                        .containerRelativeFrame(.horizontal)
                        .id(i)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .scrollPosition(id: $page)
        .frame(maxHeight: 640)
        .overlay {
            LinearGradient(stops: [.init(color: C.ink.opacity(0.55), location: 0), .init(color: .clear, location: 0.18),
                                   .init(color: .clear, location: 0.8), .init(color: C.ink, location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .bottom) {
            if images.count > 1 {
                HStack(spacing: 6) {
                    ForEach(images.indices, id: \.self) { i in
                        Capsule()
                            .fill(Color.white.opacity((page ?? 0) == i ? 0.95 : 0.35))
                            .frame(width: (page ?? 0) == i ? 16 : 6, height: 6)
                    }
                }
                .animation(.snappy, value: page)
                .padding(.bottom, R.spacingSpace16)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: Title and description

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace12) {
            Text(CometCopy.pdpTitle)
                .font(CometFont.display(28))
                .tracking(-0.6)
                .foregroundStyle(M.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            ForEach(CometCopy.pdpDescription, id: \.self) { paragraph in
                Text(paragraph)
                    .backstageText(.body2)
                    .foregroundStyle(M.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Notices

    private func bookedNotice(_ booking: CometBooking) -> some View {
        CometNotice(tone: booking.status == .confirmed ? .neutral : .pending,
                    text: booking.status == .confirmed ? CometUI.alreadyReserved : CometUI.paymentPending,
                    detail: booking.status == .confirmed ? nil : CometUI.paymentPendingDetail,
                    actionTitle: booking.status == .confirmed ? CometUI.viewBooking : CometUI.checkStatus) {
            if booking.status == .confirmed {
                store.path.append(.pass)
            } else {
                Task { await store.checkPending() }
            }
        }
    }

    @ViewBuilder
    private var paymentNotice: some View {
        switch store.payment {
        case .failed:
            CometNotice(tone: .warning, text: CometUI.paymentFailed)
        case .cancelled:
            CometNotice(tone: .neutral, text: CometUI.paymentCancelled)
        case .error(let error):
            CometNotice(tone: .warning, text: CometUI.message(for: error))
        default:
            EmptyView()
        }
    }

    // MARK: Pair

    private var preferences: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace12) {
            CometSectionTitle(CometCopy.selectPreference)
            VStack(spacing: R.spacingSpace8) {
                ForEach(store.config.pdpEditions) { edition in
                    pairRow(edition)
                }
            }
        }
    }

    private func pairRow(_ edition: CometEdition) -> some View {
        let selected = store.selectedEdition == edition.id
        let unavailable = store.isUnavailable(edition.id)
        return Button {
            withAnimation(.snappy(duration: 0.25)) { store.choose(edition.id, source: "picker") }
        } label: {
            HStack(spacing: R.spacingSpace12) {
                CometImage(name: edition.image, maxPixel: 260, zoom: 1.7, focus: UnitPoint(x: 0.5, y: 0.47))
                    .frame(width: 56, height: 68)
                    .clipShape(RoundedRectangle(cornerRadius: R.cornerRadiusCorner8, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: R.spacingSpace4) {
                    Text(edition.name)
                        .backstageText(.label1)
                        .foregroundStyle(M.textPrimary)
                    if unavailable {
                        Text(CometUI.unavailable).backstageText(.body3).foregroundStyle(C.warning)
                    } else if let range = sizeRange(edition.id) {
                        Text(range).backstageText(.body3).foregroundStyle(M.textSecondary)
                    }
                }
                Spacer(minLength: R.spacingSpace8)
                radio(selected)
            }
            .padding(R.spacingSpace12)
            .background(selected ? C.surfaceSelected : C.surface, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous)
                .strokeBorder(selected ? C.cream.opacity(0.7) : C.hairline, lineWidth: R.stroke1Px))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(unavailable)
        .opacity(unavailable ? 0.55 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    /// From the size run the backend returns, e.g. "UK 3–12".
    private func sizeRange(_ edition: String) -> String? {
        let run = store.sizes(for: edition)
        guard store.needsSize, let first = run.first, let last = run.last else { return nil }
        return first == last ? "UK \(first.label)" : "UK \(first.label)–\(last.label)"
    }

    private func radio(_ on: Bool) -> some View {
        Image(systemName: on ? "largecircle.fill.circle" : "circle")
            .font(.system(size: 20))
            .foregroundStyle(on ? C.cream : M.iconTertiary)
            .accessibilityHidden(true)
    }

    // MARK: Store

    private var stores: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace12) {
            CometSectionTitle(CometUI.chooseStore)
            VStack(spacing: R.spacingSpace8) {
                ForEach(store.config.stores) { s in
                    let selected = store.selectedStore == s.id
                    let soldOut = store.isSoldOut(s.id)
                    Button {
                        withAnimation(.snappy(duration: 0.25)) { store.selectedStore = s.id }
                    } label: {
                        HStack(spacing: R.spacingSpace12) {
                            Image(systemName: "mappin.and.ellipse")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(C.cream)
                                .frame(width: 36, height: 36)
                                .background(C.surface, in: Circle())
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.city).backstageText(.label1).foregroundStyle(M.textPrimary)
                                Text(s.area).backstageText(.body3).foregroundStyle(M.textSecondary)
                            }
                            Spacer(minLength: R.spacingSpace8)
                            if soldOut {
                                Text(CometUI.soldOut)
                                    .backstageText(.label3)
                                    .foregroundStyle(C.warning)
                                    .padding(.horizontal, R.spacingSpace8)
                                    .padding(.vertical, R.spacingSpace4)
                                    .background(C.warning.opacity(0.12), in: Capsule())
                            } else {
                                radio(selected)
                            }
                        }
                        .padding(R.spacingSpace12)
                        .background(selected ? C.surfaceSelected : C.surface, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous)
                            .strokeBorder(selected ? C.cream.opacity(0.7) : C.hairline, lineWidth: R.stroke1Px))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(soldOut)
                    .opacity(soldOut ? 0.6 : 1)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
                }
            }
        }
    }

    // MARK: Size

    private var sizes: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace12) {
            HStack(alignment: .firstTextBaseline) {
                CometSectionTitle(CometUI.chooseSize)
                Spacer(minLength: R.spacingSpace8)
                Button { showsSizeChart = true } label: {
                    Label(CometUI.sizeChart, systemImage: "ruler").labelStyle(.titleAndIcon)
                }
                .buttonStyle(BackstageTextButtonStyle())
            }
            if let edition = store.selectedEdition, !store.isUnavailable(edition) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 56, maximum: 72), spacing: R.spacingSpace8)],
                          alignment: .leading, spacing: R.spacingSpace8) {
                    ForEach(store.sizes(for: edition), id: \.label) { size in
                        sizeChip(size)
                    }
                }
            } else {
                Text(CometUI.pickPairFirst)
                    .backstageText(.body3)
                    .foregroundStyle(M.textSecondary)
            }
        }
    }

    private func sizeChip(_ size: CometSize) -> some View {
        let on = store.selectedSize == size.label
        return Button {
            withAnimation(.snappy(duration: 0.2)) { store.selectedSize = size.label }
        } label: {
            Text(size.label)
                .font(.custom("BeVietnamPro-Medium", size: 14, relativeTo: .body))
                .strikethrough(!size.available)
                .foregroundStyle(on ? C.ink : (size.available ? M.textPrimary : M.textTertiary))
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(on ? C.cream : C.surface, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner12, style: .continuous)
                    .strokeBorder(on ? C.cream : C.hairline, lineWidth: R.stroke1Px))
        }
        .buttonStyle(.plain)
        .disabled(!size.available)
        .accessibilityLabel(size.available ? "UK \(size.label)" : "UK \(size.label), \(CometUI.unavailable)")
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Dock

    private var dock: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            let now = store.now()
            let phase = store.phase(at: now)
            DropCTADock(radius: 28) {
                if store.booking == nil {
                    CometRefundLine()
                    if phase == .live, !store.selectionComplete, !store.isOffline {
                        Text(store.needsSize ? CometUI.needPairStoreSize : CometUI.needPairStore)
                            .backstageText(.label3)
                            .foregroundStyle(M.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                Button {
                    if store.booking != nil {
                        store.path.append(.pass)
                    } else {
                        Task { await store.reserve() }
                    }
                } label: {
                    Group {
                        if store.payment == .holding {
                            ProgressView().tint(M.textInverse)
                        } else {
                            Text(buttonLabel(phase, now: now))
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(BackstagePrimaryButtonStyle())
                .disabled(!buttonEnabled(phase))
            }
        }
    }

    private func buttonLabel(_ phase: CometDropPhase?, now: Date) -> String {
        if store.booking != nil { return CometUI.viewBooking }
        switch phase {
        case nil:
            return CometUI.loading
        case .teaser:
            return "\(CometUI.opensIn) \(CometCountdown(from: now, to: store.schedule.opens).short)"
        case .live:
            return store.isOffline ? CometUI.offline : CometUI.reserve(store.config.reserveAmount)
        case .closed, .event, .ended:
            return CometUI.bookingClosed
        }
    }

    private func buttonEnabled(_ phase: CometDropPhase?) -> Bool {
        if store.booking != nil { return true }
        return phase == .live && !store.isOffline && store.selectionComplete && store.payment != .holding
    }
}

// MARK: - Payment (test mode)

/// District's checkout sheet in test mode, on the same pattern as the Palmonas POP pay sheet: UPI methods, a secure
/// line, one primary button. A segmented control picks the test outcome; nothing is charged.
struct CometPaySheet: View {
    let hold: CometHold
    @Environment(CometDropStore.self) private var store
    @State private var method = "gpay"
    @State private var outcome: CometPaymentOutcome = .success

    private static let methods: [(id: String, name: String, mark: String, tint: UInt32)] = [
        ("gpay", "Google Pay", "G", 0x1A73E8FF),
        ("phonepe", "PhonePe", "Pe", 0x5F259FFF),
        ("paytm", "Paytm UPI", "P", 0x00BAF2FF),
        ("upi", "Pay with any UPI ID", "@", 0x3A3A44FF),
    ]

    private var paying: Bool { store.payment == .paying }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: R.spacingSpace16) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(CometUI.pay(hold.amount)).backstageText(.title1).foregroundStyle(M.textPrimary)
                        Text(summary).backstageText(.body3).foregroundStyle(M.textSecondary)
                    }
                    Spacer()
                    SheetCircleButton(systemName: "xmark", label: CometUI.close) {
                        Task { await store.pay(.cancelled) }
                    }
                    .disabled(paying)
                }

                VStack(spacing: 0) {
                    ForEach(Array(Self.methods.enumerated()), id: \.element.id) { i, m in
                        if i > 0 { Rectangle().fill(M.borderSubtle).frame(height: R.stroke1Px).padding(.leading, 60) }
                        Button { method = m.id } label: {
                            HStack(spacing: R.spacingSpace12) {
                                Text(m.mark)
                                    .font(.custom("BeVietnamPro-Bold", size: 14))
                                    .foregroundStyle(m.id == "gpay" ? Color(rgba: m.tint) : .white)
                                    .frame(width: 36, height: 36)
                                    .background(m.id == "gpay" ? Color.white : Color(rgba: m.tint), in: Circle())
                                Text(m.name).backstageText(.body2).foregroundStyle(M.textPrimary)
                                Spacer()
                                Image(systemName: method == m.id ? "largecircle.fill.circle" : "circle")
                                    .font(.system(size: 20))
                                    .foregroundStyle(method == m.id ? C.cream : M.iconTertiary)
                            }
                            .padding(.horizontal, R.spacingSpace12)
                            .frame(minHeight: 60)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(method == m.id ? .isSelected : [])
                    }
                }
                .background(M.surfacePrimary, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16))

                VStack(alignment: .leading, spacing: R.spacingSpace8) {
                    Label(CometUI.testMode, systemImage: "testtube.2")
                        .backstageText(.label2)
                        .foregroundStyle(C.cream)
                    Picker(CometUI.testOutcome, selection: $outcome) {
                        ForEach(CometPaymentOutcome.allCases, id: \.self) { o in
                            Text(o.rawValue.capitalized).tag(o)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(R.spacingSpace12)
                .background(C.cream.opacity(0.06), in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16))
                .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16).strokeBorder(C.cream.opacity(0.25), lineWidth: R.stroke1Px))

                CometRefundLine()

                Button { Task { await store.pay(outcome) } } label: {
                    Group {
                        if paying {
                            ProgressView().tint(M.textInverse)
                        } else {
                            Text(CometUI.pay(hold.amount))
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(BackstagePrimaryButtonStyle())
                .allowsHitTesting(!paying)
            }
            .padding(20)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.large])
        .presentationDragIndicator(paying ? .hidden : .visible)
        .presentationBackground(M.backgroundSecondary)
        .interactiveDismissDisabled(paying)
        .preferredColorScheme(.dark)
    }

    private var summary: String {
        let r = hold.request
        let parts = [store.config.edition(r.editionID)?.name, r.size.map { "UK \($0)" }, store.config.store(r.storeID)?.city]
        return parts.compactMap { $0 }.joined(separator: " · ")
    }
}

// MARK: - Size chart

struct CometSizeChartSheet: View {
    @Environment(CometDropStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace16) {
            HStack {
                Text(CometUI.sizeChart).backstageText(.title1).foregroundStyle(M.textPrimary)
                Spacer()
                SheetCircleButton(systemName: "xmark", label: CometUI.close) { dismiss() }
            }
            CometImage(name: store.config.sizeChartImage, maxPixel: 1600)
                .aspectRatio(3 / 4, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous))
            Spacer(minLength: 0)
        }
        .padding(20)
        .presentationDetents([.large])
        .presentationBackground(M.backgroundSecondary)
        .preferredColorScheme(.dark)
    }
}
