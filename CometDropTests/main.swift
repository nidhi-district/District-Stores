import Foundation

// Logic tests for the Comet Secret Drop: schedule boundaries, server clock, copy, backend rules (mock), analytics.
// The app has no XCTest target, so this compiles the Foundation-only feature files with swiftc and runs on the Mac.
// Run: CometDropTests/run.sh

var passed = 0
var failed = 0

func check(_ condition: Bool, _ name: String, line: Int = #line) {
    if condition {
        passed += 1
    } else {
        failed += 1
        print("FAIL [line \(line)] \(name)")
    }
}

func expect(_ error: CometDropError, _ name: String, line: Int = #line, _ op: () async throws -> Void) async {
    do {
        try await op()
        check(false, "\(name): no error thrown", line: line)
    } catch let got as CometDropError {
        check(got == error, "\(name): expected \(error), got \(got)", line: line)
    } catch {
        check(false, "\(name): unexpected \(error)", line: line)
    }
}

let config = CometDropConfig.standard
let schedule = CometDropSchedule(config)
func ist(_ y: Int, _ mo: Int, _ d: Int, _ h: Int = 0, _ mi: Int = 0, _ se: Int = 0) -> Date {
    CometDropConfig.ist(y, mo, d, h, mi, se)
}
let utc = ISO8601DateFormatter()

// MARK: Dates are India time

check(config.bookingOpens == utc.date(from: "2026-11-27T14:30:00Z"), "booking opens 27 Nov 8 PM IST (14:30 UTC)")
check(config.bookingCloses == utc.date(from: "2026-11-30T14:30:00Z"), "booking closes 30 Nov 8 PM IST")
check(config.eventStarts == utc.date(from: "2026-12-01T14:30:00Z"), "event starts 1 Dec 8 PM IST")
check(config.eventEnds == nil, "event end not set until confirmed")

// MARK: Phase boundaries (each boundary belongs to the state it starts)

let boundaryCases: [(Date, Bool, CometDropPhase, String)] = [
    (ist(2026, 11, 26, 12), false, .teaser, "day before booking"),
    (ist(2026, 11, 27, 19, 59, 59), false, .teaser, "27 Nov 19:59:59"),
    (ist(2026, 11, 27, 20), false, .live, "27 Nov 20:00:00"),
    (ist(2026, 11, 30, 19, 59, 59), false, .live, "30 Nov 19:59:59"),
    (ist(2026, 11, 30, 20), false, .closed, "30 Nov 20:00:00"),
    (ist(2026, 12, 1, 19, 59, 59), false, .closed, "1 Dec 19:59:59"),
    (ist(2026, 12, 1, 20), false, .event, "1 Dec 20:00:00"),
    (ist(2026, 12, 3, 9), false, .event, "event holds until an end is set or switched"),
    (ist(2026, 11, 20, 9), true, .ended, "ended switch overrides teaser"),
    (ist(2026, 11, 28, 9), true, .ended, "ended switch overrides live"),
    (ist(2026, 12, 1, 21), true, .ended, "ended switch overrides event"),
]
for (date, endedSwitch, expected, name) in boundaryCases {
    check(schedule.phase(at: date, endedSwitch: endedSwitch) == expected, "phase \(name) → \(expected)")
}
check(schedule.phase(at: config.bookingOpens.addingTimeInterval(-0.001), endedSwitch: false) == .teaser, "1 ms before opening is teaser")
check(schedule.phase(at: config.bookingCloses.addingTimeInterval(-0.001), endedSwitch: false) == .live, "1 ms before close is live")

let withEnd = CometDropSchedule(opens: config.bookingOpens, closes: config.bookingCloses, eventStarts: config.eventStarts,
                                eventEnds: ist(2026, 12, 1, 23))
check(withEnd.phase(at: ist(2026, 12, 1, 22, 59, 59), endedSwitch: false) == .event, "configured end: still event at 22:59:59")
check(withEnd.phase(at: ist(2026, 12, 1, 23), endedSwitch: false) == .ended, "configured end: ended at 23:00")

// MARK: Countdown

check(schedule.countdownTarget(for: .teaser) == config.bookingOpens, "teaser counts to opening")
check(schedule.countdownTarget(for: .live) == config.bookingCloses, "live counts to close")
check(schedule.countdownTarget(for: .closed) == config.eventStarts, "closed counts to doors")
check(schedule.countdownTarget(for: .event) == nil && schedule.countdownTarget(for: .ended) == nil, "no countdown on event night or after")
let countdown = CometCountdown(from: ist(2026, 11, 26, 18, 45, 51), to: config.bookingOpens)
check(countdown.values == [1, 1, 14, 9], "26 Nov 18:45:51 → 1d 1h 14m 9s (got \(countdown.values))")
check(countdown.short == "1d 1h", "short form")
check(countdown.spoken == "1 day, 1 hour, 14 minutes", "spoken form, to the minute (got \(countdown.spoken))")
check(CometCountdown(from: config.bookingOpens.addingTimeInterval(3), to: config.bookingOpens).values == [0, 0, 0, 0], "never negative")
check(schedule.nextBoundary(after: ist(2026, 11, 28)) == config.bookingCloses, "next boundary while live is close")
check(schedule.nextBoundary(after: ist(2026, 12, 2)) == nil, "no boundary after the event without an end time")

// MARK: Server clock ignores the device clock

let clock = CometServerClock(serverTime: ist(2026, 11, 27, 19, 59, 58), uptimeAtFetch: 1_000)
check(clock.now(uptime: 1_002) == config.bookingOpens, "server time carried on uptime: 2 s later is opening")
check(schedule.phase(at: clock.now(uptime: 1_001.5), endedSwitch: false) == .teaser, "still teaser 0.5 s before")
check(schedule.phase(at: clock.now(uptime: 1_002), endedSwitch: false) == .live, "live at the server's 8 PM")

// MARK: Copy

check(CometCopy.dateRows.map { $0.lead + $0.rest } == [
    "Book your shoe 27th November 8 PM - 30th November 8 PM",
    "Shoe Collection- 1st December 8 PM",
    "Where - Comet Stores - Bangalore (Indiranagar), Delhi (Basant Lok), Mumbai (Linking Road)",
], "date rows join back to the supplied lines exactly")
check(CometCopy.benefits[1] == "Reserve the pair you love for just ₹799, instead of paying the full price upfront, and unlock access to the exclusive launch event",
      "benefit 2 carries the one intended fix")
check(!CometCopy.benefits.joined().contains("exclusive access to the exclusive"), "benefit 2's doubled 'exclusive' is gone")
check(config.title == CometCopy.titleB && CometCopy.titleB == "Comet’s Avengers Doomsday Inspired Collection", "title defaults to option B")
check(CometCopy.titleA == "Comet X Marvel- Secret Drop", "option A kept verbatim")
check(!config.showsEventName, "event name hidden by default")
check(CometCopy.closingLine == "6 legendary pairs. One night. Doors closed.", "closing line")
check(CometCopy.faqs.count == 6 && CometCopy.terms.count == 14 && CometCopy.howTo.count == 4 && CometCopy.benefits.count == 4, "all FAQ, T&C, steps and benefits present")
check(CometCopy.nonRefundable == "The pre-booking amount is non-refundable in case of cancellation or failure to collect the reserved shoe.", "refund rule is T&C item 3")
check(config.editions.map(\.name) == ["Doctor Doom Edition", "Black Panther Edition", "Loki Edition", "Thor Edition", "Magneto Edition", "Fantastic Four Edition"],
      "Screen 1 order")
check(config.pdpEditions.map(\.name) == ["Doctor Doom Edition", "Fantastic Four Edition", "Loki Edition", "Magneto Edition", "Thor Edition", "Black Panther Edition"],
      "Screen 2 order")
check(config.edition("doom")?.line == "Greatness doesn't ask for permission. Doom does not beg. Neither should you.", "edition line verbatim")
check(CometUI.reserve(799) == "Reserve for ₹799" && CometUI.pay(799) == "Pay ₹799" && CometUI.rupees(129_999) == "₹1,29,999", "rupee labels")
check(!config.usesSevenBoxImagery && config.headerImage == "comet_header_six" && !config.carouselImages.contains("comet_carousel_3"),
      "six-box imagery by default")
// The flag default is a product decision (currently on for prototyping); the launch argument overrides it either way.

// MARK: Backend rules (mock)

func makeService(_ configure: (inout MockCometDropService.Scenario) -> Void = { _ in }) -> MockCometDropService {
    var s = MockCometDropService.Scenario()
    s.latency = .zero
    s.fixedNow = ist(2026, 11, 28, 12)
    configure(&s)
    return MockCometDropService(scenario: s)
}
let doom9 = CometReserveRequest(editionID: "doom", size: "9", storeID: "blr")

do {
    let s = makeService()
    await s.setNow(ist(2026, 11, 27, 19, 59, 59))
    await expect(.notOpenYet, "hold 1 s before opening") { _ = try await s.createHold(doom9) }
    await s.setNow(config.bookingOpens)
    let hold = try? await s.createHold(doom9)
    check(hold?.amount == 799, "hold at the opening instant, ₹799")
    await s.setNow(config.bookingCloses)
    await expect(.bookingClosed, "hold at the closing instant") { _ = try await s.createHold(doom9) }
    await s.setNow(config.eventStarts)
    await expect(.bookingClosed, "hold on event night") { _ = try await s.createHold(doom9) }
}

do {
    let s = makeService()
    await s.setEndedSwitch(true)
    await expect(.bookingClosed, "ended switch stops booking even inside the window") { _ = try await s.createHold(doom9) }
}

do {
    let s = makeService()
    let hold = try await s.createHold(doom9)
    await s.setNow(config.bookingCloses.addingTimeInterval(1))
    await expect(.bookingClosed, "window re-checked when the payment settles") {
        _ = try await s.completePayment(holdID: hold.id, outcome: .success)
    }
}

do {
    let full = makeService { $0.spotsTaken = ["blr": 100] }
    await expect(.storeSoldOut, "101st spot in a city") { _ = try await full.createHold(doom9) }
    let status = try await full.fetchStatus()
    check(status.availability.soldOutStores == ["blr"], "status flags Bangalore sold out, others open")

    let last = makeService { $0.spotsTaken = ["blr": 99] }
    let hold = try await last.createHold(doom9)
    _ = try await last.completePayment(holdID: hold.id, outcome: .success)
    check(await last.spotsTaken("blr") == 100, "100th spot taken")
    check(try await last.fetchStatus().availability.soldOutStores.contains("blr"), "city sold out at exactly 100")

    let flagged = makeService { $0.soldOutStores = ["del"] }
    await expect(.storeSoldOut, "store flagged sold out") {
        _ = try await flagged.createHold(CometReserveRequest(editionID: "doom", size: "9", storeID: "del"))
    }
}

do {
    let fields = Mirror(reflecting: try await makeService().fetchStatus().availability).children.compactMap(\.label)
    check(fields == ["soldOutStores", "unavailableEditions", "capturesSize", "sizes"], "availability carries flags only, no spot counts")
}

do {
    let booked = makeService {
        $0.existingBooking = CometBooking(id: "CMT-1", editionID: "thor", size: "8", storeID: "bom", qrToken: "T", status: .confirmed)
    }
    await expect(.alreadyBooked, "one booking per user") { _ = try await booked.createHold(doom9) }

    let s = makeService()
    await expect(.sizeRequired, "size required when captured") {
        _ = try await s.createHold(CometReserveRequest(editionID: "doom", size: nil, storeID: "blr"))
    }
    await expect(.sizeUnavailable, "Loki has no UK 3") {
        _ = try await s.createHold(CometReserveRequest(editionID: "loki", size: "3", storeID: "blr"))
    }
    await expect(.sizeUnavailable, "half sizes aren't assumed") {
        _ = try await s.createHold(CometReserveRequest(editionID: "doom", size: "9.5", storeID: "blr"))
    }
    let noSize = makeService { $0.capturesSize = false }
    let hold = try? await noSize.createHold(CometReserveRequest(editionID: "doom", size: nil, storeID: "blr"))
    check(hold != nil, "no size needed when the booking doesn't capture one")

    let out = makeService { $0.unavailableSizes = ["doom": ["9"]]; $0.unavailableEditions = ["loki"] }
    await expect(.sizeUnavailable, "out-of-stock size") { _ = try await out.createHold(doom9) }
    await expect(.editionUnavailable, "unavailable pair") {
        _ = try await out.createHold(CometReserveRequest(editionID: "loki", size: "9", storeID: "blr"))
    }
    let status = try await out.fetchStatus()
    check(status.availability.sizes["doom"]?.first(where: { $0.label == "9" })?.available == false, "status marks the size out")
    check(status.availability.sizes["loki"]?.map(\.label) == (7...12).map(String.init), "Loki run 7–12 from the backend")
    check(status.availability.sizes["thor"]?.map(\.label) == (3...12).map(String.init), "Thor run 3–12 from the backend")
}

do {
    let s = makeService { $0.offline = true }
    await expect(.offline, "offline status") { _ = try await s.fetchStatus() }
    await expect(.offline, "offline hold") { _ = try await s.createHold(doom9) }
}

do {
    let s = makeService()
    let h1 = try await s.createHold(doom9)
    check(try await s.completePayment(holdID: h1.id, outcome: .failed) == .failed, "failed payment")
    check(try await s.fetchStatus().booking == nil, "no booking after a failure")
    let h2 = try await s.createHold(doom9)
    check(try await s.completePayment(holdID: h2.id, outcome: .cancelled) == .cancelled, "cancelled payment")
    check(await s.spotsTaken("blr") == 0, "failed and cancelled payments take no spot")
    await expect(.unknownHold, "a settled hold can't be paid twice") { _ = try await s.completePayment(holdID: h2.id, outcome: .success) }

    let h3 = try await s.createHold(doom9)
    if case .confirmed(let b) = try await s.completePayment(holdID: h3.id, outcome: .success) {
        check(b.status == .confirmed && !b.qrToken.isEmpty && b.storeID == "blr" && b.editionID == "doom" && b.size == "9",
              "confirmed booking carries pair, size, store and a QR token")
    } else {
        check(false, "success should confirm")
    }
}

do {
    let s = makeService()
    let h = try await s.createHold(doom9)
    if case .pending(let b) = try await s.completePayment(holdID: h.id, outcome: .pending) {
        check(b.status == .paymentPending && b.qrToken.isEmpty, "pending booking has no QR yet")
    } else {
        check(false, "pending should be pending")
    }
    await expect(.alreadyBooked, "pending booking blocks a second reservation") { _ = try await s.createHold(doom9) }
    let settled = try await s.fetchStatus().booking
    check(settled?.status == .confirmed && settled?.qrToken.isEmpty == false, "pending settles to confirmed with a QR")
}

// MARK: Debug scenarios

do {
    let sc = MockCometDropService.Scenario.fromLaunchArguments(["-cometNow", "2026-11-27T19:59:50", "-cometSoldOut", "blr,del", "-cometBooked"])
    let serverNow = Date().addingTimeInterval(sc.clockOffset)
    check(abs(serverNow.timeIntervalSince(ist(2026, 11, 27, 19, 59, 50))) < 2, "-cometNow sets the server clock in IST")
    check(sc.soldOutStores == ["blr", "del"] && sc.existingBooking?.status == .confirmed, "-cometSoldOut and -cometBooked")
    let ended = MockCometDropService.Scenario.fromLaunchArguments(["-cometPhase", "ended"])
    check(ended.endedSwitch, "-cometPhase ended flips the remote switch")
}

// MARK: Analytics

let recorder = CometRecordingSink()
CometAnalytics.sink = recorder
CometAnalytics.track(.pageView(screen: "landing", phase: .live, source: "stores_banner"))
CometAnalytics.track(.boxReveal(edition: "doom", method: "tap"))
CometAnalytics.track(.pairSelected(edition: "loki", source: "picker"))
CometAnalytics.track(.reserveTapped(edition: "loki", store: "del", size: "9", phase: .live))
CometAnalytics.track(.paymentResult(result: "success", edition: "loki"))
CometAnalytics.track(.faqOpened(index: 2))
check(recorder.events.map(\.name) == ["comet_drop_page_view", "comet_drop_box_reveal", "comet_drop_pair_selected",
                                       "comet_drop_reserve_tapped", "comet_drop_payment_result", "comet_drop_faq_opened"], "event names")
check(recorder.events[3].properties == ["edition": "loki", "store": "del", "size": "9", "phase": "live"], "reserve tapped properties")
check(recorder.events[0].properties["phase"] == "live", "page view carries the state")

print("\(passed) passed, \(failed) failed")
exit(failed == 0 ? 0 : 1)
