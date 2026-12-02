import Foundation

/// What the app needs from the backend for the Secret Drop. The real implementation sits on District's booking,
/// payment and ticketing services; `MockCometDropService` stands in for them here.
///
/// Rules the backend owns (the app only reflects them): the booking window, 100 spots per city, one booking per user,
/// stock per pair and size, and the QR token. The status deliberately carries no spot counts, so the app can't show
/// remaining-spot numbers.
protocol CometDropService: Sendable {
    func fetchStatus() async throws -> CometDropStatus
    /// Validates a reservation and holds it while the user pays.
    func createHold(_ request: CometReserveRequest) async throws -> CometHold
    /// Settles the hold with the payment result (test outcomes only in this prototype).
    func completePayment(holdID: String, outcome: CometPaymentOutcome) async throws -> CometPaymentResult
}

struct CometDropStatus: Sendable, Equatable {
    /// Server time at the moment of the response. The app anchors its clock to it.
    var serverTime: Date
    /// Remote switch for the "Ended" state.
    var endedSwitch: Bool
    var availability: CometAvailability
    var booking: CometBooking?
}

struct CometAvailability: Sendable, Equatable {
    /// Stores (cities) with no spots left. A flag, never a count.
    var soldOutStores: Set<String>
    var unavailableEditions: Set<String>
    /// Whether this booking captures a size at all.
    var capturesSize: Bool
    /// Size run per pair, in order, with what's in stock.
    var sizes: [String: [CometSize]]
}

struct CometSize: Hashable, Sendable {
    let label: String
    let available: Bool
}

struct CometBooking: Sendable, Equatable {
    enum Status: String, Sendable { case confirmed, paymentPending }
    let id: String
    let editionID: String
    let size: String?
    let storeID: String
    /// Issued by the backend; the app only draws it. Empty until the payment is confirmed.
    let qrToken: String
    var status: Status
}

struct CometReserveRequest: Sendable, Equatable {
    let editionID: String
    let size: String?
    let storeID: String
}

struct CometHold: Sendable, Equatable {
    let id: String
    let amount: Int
    let request: CometReserveRequest
}

enum CometPaymentOutcome: String, CaseIterable, Sendable {
    case success, pending, failed, cancelled
}

enum CometPaymentResult: Sendable, Equatable {
    case confirmed(CometBooking)
    case pending(CometBooking)
    case failed
    case cancelled
}

enum CometDropError: Error, Equatable, Sendable {
    case offline
    case notOpenYet
    case bookingClosed
    case storeSoldOut
    case editionUnavailable
    case sizeUnavailable
    case sizeRequired
    case alreadyBooked
    case unknownHold
}

// MARK: - Mock backend

/// In-memory stand-in for the backend, with the same rules. Test and preview only: no network, no real payment.
actor MockCometDropService: CometDropService {
    struct Scenario: Sendable {
        /// Server clock = device clock + offset, unless `fixedNow` pins it (tests).
        var clockOffset: TimeInterval = 0
        var fixedNow: Date? = nil
        var endedSwitch = false
        var offline = false
        var soldOutStores: Set<String> = []
        var unavailableEditions: Set<String> = []
        /// Out-of-stock sizes per pair.
        var unavailableSizes: [String: Set<String>] = [:]
        var capturesSize = true
        var existingBooking: CometBooking? = nil
        /// Spots already taken per store (hidden from the app).
        var spotsTaken: [String: Int] = [:]
        var spotsPerCity = 100
        /// A pending payment settles as confirmed on the next status check.
        var pendingSettles = true
        var latency: Duration = .milliseconds(450)
    }

    private var scenario: Scenario
    private let schedule: CometDropSchedule
    private let config: CometDropConfig
    private var holds: [String: CometHold] = [:]
    private var booking: CometBooking?

    init(config: CometDropConfig = .standard, scenario: Scenario = Scenario()) {
        self.config = config
        self.schedule = CometDropSchedule(config)
        self.scenario = scenario
        self.booking = scenario.existingBooking
    }

    // Test hooks
    func setNow(_ date: Date) { scenario.fixedNow = date }
    func setOffline(_ offline: Bool) { scenario.offline = offline }
    func setEndedSwitch(_ on: Bool) { scenario.endedSwitch = on }
    func spotsTaken(_ store: String) -> Int { scenario.spotsTaken[store, default: 0] }

    private var now: Date { scenario.fixedNow ?? Date().addingTimeInterval(scenario.clockOffset) }

    private func respond() async throws {
        if scenario.latency > .zero { try? await Task.sleep(for: scenario.latency) }
        if scenario.offline { throw CometDropError.offline }
    }

    private func isSoldOut(_ store: String) -> Bool {
        scenario.soldOutStores.contains(store) || scenario.spotsTaken[store, default: 0] >= scenario.spotsPerCity
    }

    func fetchStatus() async throws -> CometDropStatus {
        try await respond()
        if var b = booking, b.status == .paymentPending, scenario.pendingSettles {
            b = CometBooking(id: b.id, editionID: b.editionID, size: b.size, storeID: b.storeID, qrToken: Self.token(), status: .confirmed)
            booking = b
        }
        let sizes = Dictionary(uniqueKeysWithValues: CometDropConfig.briefSizeRuns.map { id, run in
            (id, run.map { CometSize(label: String($0), available: !(scenario.unavailableSizes[id]?.contains(String($0)) ?? false)) })
        })
        return CometDropStatus(
            serverTime: now,
            endedSwitch: scenario.endedSwitch,
            availability: CometAvailability(soldOutStores: Set(config.stores.map(\.id).filter(isSoldOut)),
                                            unavailableEditions: scenario.unavailableEditions,
                                            capturesSize: scenario.capturesSize,
                                            sizes: sizes),
            booking: booking)
    }

    func createHold(_ request: CometReserveRequest) async throws -> CometHold {
        try await respond()
        try validate(request)
        let hold = CometHold(id: "HOLD-" + Self.code(6), amount: config.reserveAmount, request: request)
        holds[hold.id] = hold
        return hold
    }

    func completePayment(holdID: String, outcome: CometPaymentOutcome) async throws -> CometPaymentResult {
        try await respond()
        guard let hold = holds.removeValue(forKey: holdID) else { throw CometDropError.unknownHold }
        switch outcome {
        case .failed: return .failed
        case .cancelled: return .cancelled
        case .success, .pending:
            // Re-check at settlement: the window or the last spot may have gone while the user was paying.
            try validate(hold.request)
            scenario.spotsTaken[hold.request.storeID, default: 0] += 1
            let b = CometBooking(id: "CMT-" + Self.code(6), editionID: hold.request.editionID, size: hold.request.size,
                                 storeID: hold.request.storeID, qrToken: outcome == .success ? Self.token() : "",
                                 status: outcome == .success ? .confirmed : .paymentPending)
            booking = b
            return outcome == .success ? .confirmed(b) : .pending(b)
        }
    }

    private func validate(_ r: CometReserveRequest) throws {
        let phase = schedule.phase(at: now, endedSwitch: scenario.endedSwitch)
        switch phase {
        case .teaser: throw CometDropError.notOpenYet
        case .closed, .event, .ended: throw CometDropError.bookingClosed
        case .live: break
        }
        if booking != nil { throw CometDropError.alreadyBooked }
        if isSoldOut(r.storeID) { throw CometDropError.storeSoldOut }
        guard CometDropConfig.briefSizeRuns[r.editionID] != nil, !scenario.unavailableEditions.contains(r.editionID) else {
            throw CometDropError.editionUnavailable
        }
        if scenario.capturesSize {
            guard let size = r.size else { throw CometDropError.sizeRequired }
            let run = CometDropConfig.briefSizeRuns[r.editionID]!.map(String.init)
            if !run.contains(size) || (scenario.unavailableSizes[r.editionID]?.contains(size) ?? false) {
                throw CometDropError.sizeUnavailable
            }
        }
    }

    private static func code(_ n: Int) -> String {
        String((0..<n).map { _ in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".randomElement()! })
    }

    /// Stand-in for the backend's signed entry token.
    private static func token() -> String { "MOCK-COMET-ENTRY-" + code(16) }
}

// MARK: - Debug scenarios

extension MockCometDropService.Scenario {
    /// Debug launch arguments, so any state can be previewed:
    /// `-cometPhase teaser|live|closed|event|ended`, `-cometNow 2026-11-27T19:59:50` (IST),
    /// `-cometBooked`, `-cometPending`, `-cometSoldOut blr,del`, `-cometUnavailable loki`,
    /// `-cometSizesOut doom:9,10`, `-cometNoSize`, `-cometOffline`, `-cometSlow`.
    static func fromLaunchArguments(_ args: [String], config: CometDropConfig = .standard) -> Self {
        var s = Self()
        func value(_ flag: String) -> String? {
            guard let i = args.firstIndex(of: flag), i + 1 < args.count, !args[i + 1].hasPrefix("-") else { return nil }
            return args[i + 1]
        }
        let target: Date? = {
            if let raw = value("-cometNow") {
                let f = DateFormatter()
                f.locale = Locale(identifier: "en_US_POSIX")
                f.timeZone = CometDropConfig.timeZone
                f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
                return f.date(from: raw)
            }
            switch value("-cometPhase") {
            case "teaser": return config.bookingOpens.addingTimeInterval(-(26 * 3_600 + 14 * 60 + 9))
            case "live": return config.bookingOpens.addingTimeInterval(2 * 3_600)
            case "closed": return config.bookingCloses.addingTimeInterval(3_600)
            case "event", "ended": return config.eventStarts.addingTimeInterval(30 * 60)
            default: return nil
            }
        }()
        if let target { s.clockOffset = target.timeIntervalSinceNow }
        if value("-cometPhase") == "ended" { s.endedSwitch = true }
        if args.contains("-cometBooked") || args.contains("-cometPending") {
            let pending = args.contains("-cometPending")
            s.existingBooking = CometBooking(id: "CMT-7QK2XD", editionID: "doom", size: "9", storeID: "blr",
                                             qrToken: pending ? "" : "MOCK-COMET-ENTRY-PREVIEW0000000",
                                             status: pending ? .paymentPending : .confirmed)
        }
        if let raw = value("-cometSoldOut") { s.soldOutStores = Set(raw.split(separator: ",").map(String.init)) }
        if let raw = value("-cometUnavailable") { s.unavailableEditions = Set(raw.split(separator: ",").map(String.init)) }
        if let raw = value("-cometSizesOut") {
            let parts = raw.split(separator: ":")
            if parts.count == 2 { s.unavailableSizes[String(parts[0])] = Set(parts[1].split(separator: ",").map(String.init)) }
        }
        s.capturesSize = !args.contains("-cometNoSize")
        s.offline = args.contains("-cometOffline")
        if args.contains("-cometSlow") { s.latency = .seconds(3) }
        return s
    }
}
