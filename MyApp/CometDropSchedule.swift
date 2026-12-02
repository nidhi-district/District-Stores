import Foundation

/// Which state the Secret Drop is in, worked out from server time. Foundation-only (see CometDropTests/).
enum CometDropPhase: String, CaseIterable, Sendable {
    /// Before booking opens: countdown to opening, reserving disabled.
    case teaser
    /// Booking window: countdown to close, reserving enabled.
    case live
    /// Booking closed, event not started: reserving disabled.
    case closed
    /// Event night: booked users get their QR one tap away.
    case event
    /// Remote switch (or the end time, once confirmed).
    case ended
}

struct CometDropSchedule: Sendable, Equatable {
    let opens: Date
    let closes: Date
    let eventStarts: Date
    let eventEnds: Date?

    init(opens: Date, closes: Date, eventStarts: Date, eventEnds: Date?) {
        self.opens = opens
        self.closes = closes
        self.eventStarts = eventStarts
        self.eventEnds = eventEnds
    }

    init(_ config: CometDropConfig) {
        self.init(opens: config.bookingOpens, closes: config.bookingCloses, eventStarts: config.eventStarts, eventEnds: config.eventEnds)
    }

    /// Each boundary belongs to the state it starts: 8:00:00 PM on 27 Nov is already live.
    func phase(at now: Date, endedSwitch: Bool) -> CometDropPhase {
        if endedSwitch { return .ended }
        if let end = eventEnds, now >= end { return .ended }
        if now >= eventStarts { return .event }
        if now >= closes { return .closed }
        if now >= opens { return .live }
        return .teaser
    }

    /// What the countdown runs to in each state, if anything.
    func countdownTarget(for phase: CometDropPhase) -> Date? {
        switch phase {
        case .teaser: opens
        case .live: closes
        case .closed: eventStarts
        case .event, .ended: nil
        }
    }

    /// The next time the state changes on its own, so the app can re-check with the server then.
    func nextBoundary(after now: Date) -> Date? {
        [opens, closes, eventStarts, eventEnds].compactMap { $0 }.filter { $0 > now }.min()
    }
}

/// Days, hours, minutes and seconds left, never negative.
struct CometCountdown: Equatable, Sendable {
    let days: Int, hours: Int, minutes: Int, seconds: Int

    init(from now: Date, to target: Date) {
        let total = max(0, Int(target.timeIntervalSince(now).rounded(.down)))
        days = total / 86_400
        hours = total % 86_400 / 3_600
        minutes = total % 3_600 / 60
        seconds = total % 60
    }

    var values: [Int] { [days, hours, minutes, seconds] }

    /// Spoken form, to the minute (VoiceOver shouldn't re-read every second).
    var spoken: String {
        func part(_ n: Int, _ one: String, _ many: String) -> String? { n > 0 ? "\(n) \(n == 1 ? one : many)" : nil }
        let parts = [part(days, "day", "days"), part(hours, "hour", "hours"), part(minutes, "minute", "minutes")].compactMap { $0 }
        return parts.isEmpty ? "less than a minute" : parts.joined(separator: ", ")
    }

    /// Short form for a button: "1d 2h", "3h 4m", "5m".
    var short: String {
        if days > 0 { return "\(days)d \(hours)h" }
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(max(1, minutes))m"
    }
}

/// Server time, carried forward on the device's monotonic clock (`systemUptime`), so changing the phone's clock or
/// time zone changes nothing. Re-anchored on every successful status fetch.
struct CometServerClock: Sendable, Equatable {
    let serverTime: Date
    let uptimeAtFetch: TimeInterval

    func now(uptime: TimeInterval = ProcessInfo.processInfo.systemUptime) -> Date {
        serverTime.addingTimeInterval(uptime - uptimeAtFetch)
    }
}
