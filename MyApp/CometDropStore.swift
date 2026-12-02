import SwiftUI
import Observation

/// Comet Secret Drop, presented full screen from the Stores header banner:
/// landing (CometDropLanding.swift) → product page (CometDropPDP.swift) → booking pass (CometDropPass.swift).
///
/// Everything the backend owns comes through `CometDropService`; this prototype runs on `MockCometDropService`.
/// Debug launch arguments are listed on `MockCometDropService.Scenario.fromLaunchArguments` and `CometDropStore.makeDefault`.

enum CometRoute: Hashable {
    case product
    case pass
}

struct CometDropPresentation: Identifiable {
    let id = UUID()
}

extension CometHold: Identifiable {}

/// State shared by the three screens.
@MainActor
@Observable
final class CometDropStore {
    enum LoadState: Equatable {
        case loading, ready
        case failed(CometDropError?)
    }

    enum PaymentState: Equatable {
        case idle, holding, paying, pending, failed, cancelled
        case error(CometDropError)
    }

    let config: CometDropConfig
    let schedule: CometDropSchedule
    @ObservationIgnored private let service: CometDropService
    @ObservationIgnored private var boundaryTask: Task<Void, Never>?
    /// Set once the open hold has a payment result, so dismissing the sheet isn't counted as a cancel.
    @ObservationIgnored private var holdSettled = false

    private(set) var loadState: LoadState = .loading
    private(set) var status: CometDropStatus?
    private(set) var clock: CometServerClock?
    /// A refresh failed offline while earlier data is still on screen.
    private(set) var isOffline = false

    var path: [CometRoute] = []
    var revealed: Set<String> = []
    /// The pair on the stage under the boxes.
    var focused: String?
    var selectedEdition: String?
    var selectedStore: String?
    /// The store for the city the user browses District in. The landing shows only this one. The prototype has no
    /// location, so it defaults to Delhi (`-cometCity blr|del|bom` overrides); the app's city selection feeds it.
    var userCity = "del"
    var homeStore: CometStore? { config.stores.first { $0.id == userCity } ?? config.stores.first }
    var selectedSize: String?
    var payment: PaymentState = .idle
    /// Drives the payment sheet.
    var activeHold: CometHold?
    /// The portal has finished opening (the landing then docks the Comet logo into its header).
    var introDone = false

    init(config: CometDropConfig = .standard, service: CometDropService) {
        self.config = config
        self.schedule = CometDropSchedule(config)
        self.service = service
    }

    // MARK: Derived

    var booking: CometBooking? { status?.booking }
    var availability: CometAvailability? { status?.availability }
    var needsSize: Bool { availability?.capturesSize ?? true }

    /// Server time. Before the first response there is none, so phase-dependent UI shows its loading state.
    func now() -> Date { clock?.now() ?? Date() }

    func phase(at date: Date) -> CometDropPhase? {
        guard let status else { return nil }
        return schedule.phase(at: date, endedSwitch: status.endedSwitch)
    }

    var currentPhase: CometDropPhase? { phase(at: now()) }

    func sizes(for edition: String) -> [CometSize] { availability?.sizes[edition] ?? [] }

    func isUnavailable(_ edition: String) -> Bool { availability?.unavailableEditions.contains(edition) ?? false }

    func isSoldOut(_ store: String) -> Bool { availability?.soldOutStores.contains(store) ?? false }

    /// The reserve button's prerequisites.
    var selectionComplete: Bool {
        guard let e = selectedEdition, let s = selectedStore, !isUnavailable(e), !isSoldOut(s) else { return false }
        if needsSize {
            guard let size = selectedSize, sizes(for: e).contains(where: { $0.label == size && $0.available }) else { return false }
        }
        return true
    }

    // MARK: Loading

    func load() async {
        if status == nil { loadState = .loading }
        do {
            let s = try await service.fetchStatus()
            status = s
            clock = CometServerClock(serverTime: s.serverTime, uptimeAtFetch: ProcessInfo.processInfo.systemUptime)
            loadState = .ready
            isOffline = false
            if s.booking?.status == .confirmed, payment == .pending { payment = .idle }
            dropStaleSelection()
            scheduleBoundaryRefresh()
        } catch {
            let e = error as? CometDropError
            if status == nil {
                loadState = .failed(e)
            } else {
                isOffline = e == .offline
            }
        }
    }

    /// Re-checks with the server when the next state boundary passes, so availability and the booking stay current.
    private func scheduleBoundaryRefresh() {
        boundaryTask?.cancel()
        guard let next = schedule.nextBoundary(after: now()) else { return }
        let wait = next.timeIntervalSince(now()) + 1
        guard wait < 6 * 3_600 else { return }
        boundaryTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled else { return }
            await self?.load()
        }
    }

    private func dropStaleSelection() {
        if let e = selectedEdition, let size = selectedSize, !sizes(for: e).contains(where: { $0.label == size && $0.available }) {
            selectedSize = nil
        }
    }

    // MARK: Boxes

    /// Opens a box (or puts an open one back on the stage). The pair is preselected on the product page.
    func reveal(_ id: String) {
        focused = id
        selectedEdition = id
        dropStaleSelection()
        guard !revealed.contains(id) else { return }
        revealed.insert(id)
        CometAnalytics.track(.boxReveal(edition: id, method: "tap"))
    }

    /// "Reveal all": the view staggers the opening; this records it.
    func trackRevealAll() {
        CometAnalytics.track(.boxReveal(edition: "all", method: "reveal_all"))
        if focused == nil { focused = config.editions.first?.id }
    }

    func choose(_ id: String, source: String) {
        selectedEdition = id
        dropStaleSelection()
        CometAnalytics.track(.pairSelected(edition: id, source: source))
    }

    // MARK: Reserve and pay

    func reserve() async {
        CometAnalytics.track(.reserveTapped(edition: selectedEdition, store: selectedStore, size: selectedSize,
                                            phase: currentPhase ?? .teaser))
        guard selectionComplete, let edition = selectedEdition, let storeID = selectedStore else { return }
        payment = .holding
        do {
            let hold = try await service.createHold(CometReserveRequest(editionID: edition, size: needsSize ? selectedSize : nil,
                                                                        storeID: storeID))
            holdSettled = false
            payment = .idle
            activeHold = hold
        } catch {
            let e = error as? CometDropError ?? .unknownHold
            payment = .error(e)
            // Availability or the booking changed on the server: show the new state.
            if e != .offline { await load() }
        }
    }

    func pay(_ outcome: CometPaymentOutcome) async {
        guard let hold = activeHold else { return }
        payment = .paying
        do {
            let result = try await service.completePayment(holdID: hold.id, outcome: outcome)
            holdSettled = true
            activeHold = nil
            switch result {
            case .confirmed(let b):
                status?.booking = b
                payment = .idle
                CometAnalytics.track(.paymentResult(result: "success", edition: b.editionID))
                // Let the sheet finish closing before pushing.
                try? await Task.sleep(for: .milliseconds(400))
                path.append(.pass)
            case .pending(let b):
                status?.booking = b
                payment = .pending
                CometAnalytics.track(.paymentResult(result: "pending", edition: b.editionID))
            case .failed:
                payment = .failed
                CometAnalytics.track(.paymentResult(result: "failed", edition: hold.request.editionID))
            case .cancelled:
                payment = .cancelled
                CometAnalytics.track(.paymentResult(result: "cancelled", edition: hold.request.editionID))
            }
        } catch {
            holdSettled = true
            activeHold = nil
            payment = .error(error as? CometDropError ?? .unknownHold)
            await load()
        }
    }

    /// The sheet was swiped away without paying.
    func paymentSheetDismissed(_ hold: CometHold) {
        guard !holdSettled else { return }
        holdSettled = true
        payment = .cancelled
        CometAnalytics.track(.paymentResult(result: "cancelled", edition: hold.request.editionID))
        Task { _ = try? await service.completePayment(holdID: hold.id, outcome: .cancelled) }
    }

    func checkPending() async {
        await load()
    }

    // MARK: Factory

    /// The store the app presents. Debug builds read launch arguments: the mock scenario (see `Scenario`), plus
    /// `-cometOpen product|pass`, `-cometReveal all|doom,loki`, `-cometAnchor 0…1`, `-cometPick <edition>`, `-cometStore blr|del|bom`, `-cometSize 9`.
    static func makeDefault() -> CometDropStore {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        let store = CometDropStore(service: MockCometDropService(scenario: .fromLaunchArguments(args)))
        func value(_ flag: String) -> String? {
            guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
            return args[i + 1]
        }
        if let reveal = value("-cometReveal") {
            let ids = reveal == "all" ? store.config.editions.map(\.id) : reveal.split(separator: ",").map(String.init)
            store.revealed = Set(ids)
            store.focused = ids.last
        }
        store.selectedEdition = value("-cometPick")
        store.selectedStore = value("-cometStore")
        if let city = value("-cometCity") { store.userCity = city }
        store.selectedSize = value("-cometSize")
        switch value("-cometOpen") {
        case "product": store.path = [.product]
        case "pass": store.path = [.pass]
        default: break
        }
        return store
        #else
        return CometDropStore(service: MockCometDropService())
        #endif
    }
}

// MARK: - Root

/// Presented from the Stores banner over a clear background: a portal tears open where the banner was and the
/// landing shows through it.
struct CometDropView: View {
    @State private var store: CometDropStore
    @State private var opened: Date?
    @State private var portalDone = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Where the portal opens: the banner's centre on Stores.
    private let origin = UnitPoint(x: 0.5, y: 0.27)

    init(store: CometDropStore? = nil) {
        _store = State(initialValue: store ?? .makeDefault())
    }

    var body: some View {
        @Bindable var store = store
        GeometryReader { geo in
            let size = geo.size
            let center = CGPoint(x: origin.x * size.width, y: origin.y * size.height)
            ZStack {
                NavigationStack(path: $store.path) {
                    CometLandingView(close: { dismiss() })
                        .navigationDestination(for: CometRoute.self) { route in
                            Group {
                                switch route {
                                case .product: CometProductView()
                                case .pass: CometPassView()
                                }
                            }
                            .toolbar(.hidden, for: .navigationBar)
                        }
                        .toolbar(.hidden, for: .navigationBar)
                }
                .mask {
                    if portalDone {
                        Rectangle().ignoresSafeArea()
                    } else {
                        TimelineView(.animation) { ctx in
                            let t = opened.map { ctx.date.timeIntervalSince($0) } ?? 0
                            let r = PortalOpening.radius(at: t, origin: center, size: size) * 0.92
                            Circle()
                                .frame(width: r * 2, height: r * 2)
                                .position(center)
                                .blur(radius: 6)
                        }
                        .ignoresSafeArea()
                    }
                }

                if !portalDone {
                    TimelineView(.animation) { ctx in
                        let t = opened.map { ctx.date.timeIntervalSince($0) } ?? 0
                        PortalRim(radius: PortalOpening.radius(at: t, origin: center, size: size), center: center,
                                  time: t, intensity: PortalOpening.intensity(at: t))
                    }
                    .ignoresSafeArea()
                }
            }
        }
        .ignoresSafeArea()
        .environment(store)
        .preferredColorScheme(.dark)
        .presentationBackground(.clear)
        .task { await store.load() }
        .task { await openPortal() }
    }

    private func openPortal() async {
        if reduceMotion {
            portalDone = true
            store.introDone = true
            return
        }
        #if DEBUG
        // `-cometPortalDelay <s>` holds the portal back (to film it after the launch splash).
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-cometPortalDelay"), i + 1 < args.count, let d = Double(args[i + 1]) {
            try? await Task.sleep(for: .seconds(d))
        }
        #endif
        opened = .now
        try? await Task.sleep(for: .seconds(PortalOpening.duration))
        portalDone = true
        store.introDone = true
    }
}

#Preview {
    CometDropView()
}
