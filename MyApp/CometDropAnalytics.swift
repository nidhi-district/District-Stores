import Foundation
import os

/// Secret Drop analytics. The prototype has no analytics SDK, so events go through a swappable sink: here it logs
/// (Console, subsystem "district.cometdrop"); in the app it would forward to District's tracker with the same names
/// and properties. Foundation-only (see CometDropTests/).
enum CometAnalyticsEvent: Equatable, Sendable {
    case pageView(screen: String, phase: CometDropPhase, source: String)
    case boxReveal(edition: String, method: String)
    case pairSelected(edition: String, source: String)
    case reserveTapped(edition: String?, store: String?, size: String?, phase: CometDropPhase)
    case paymentResult(result: String, edition: String)
    case faqOpened(index: Int)

    var name: String {
        switch self {
        case .pageView: "comet_drop_page_view"
        case .boxReveal: "comet_drop_box_reveal"
        case .pairSelected: "comet_drop_pair_selected"
        case .reserveTapped: "comet_drop_reserve_tapped"
        case .paymentResult: "comet_drop_payment_result"
        case .faqOpened: "comet_drop_faq_opened"
        }
    }

    var properties: [String: String] {
        switch self {
        case let .pageView(screen, phase, source): ["screen": screen, "phase": phase.rawValue, "source": source]
        case let .boxReveal(edition, method): ["edition": edition, "method": method]
        case let .pairSelected(edition, source): ["edition": edition, "source": source]
        case let .reserveTapped(edition, store, size, phase):
            ["edition": edition ?? "none", "store": store ?? "none", "size": size ?? "none", "phase": phase.rawValue]
        case let .paymentResult(result, edition): ["result": result, "edition": edition]
        case let .faqOpened(index): ["faq_index": String(index)]
        }
    }
}

protocol CometAnalyticsSink: AnyObject {
    func send(_ event: CometAnalyticsEvent)
}

final class CometLoggingSink: CometAnalyticsSink {
    private let log = Logger(subsystem: "district.cometdrop", category: "analytics")
    func send(_ event: CometAnalyticsEvent) {
        let props = event.properties.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " ")
        log.info("\(event.name, privacy: .public) \(props, privacy: .public)")
    }
}

/// Keeps every event in memory (tests).
final class CometRecordingSink: CometAnalyticsSink {
    private(set) var events: [CometAnalyticsEvent] = []
    func send(_ event: CometAnalyticsEvent) { events.append(event) }
}

enum CometAnalytics {
    static var sink: CometAnalyticsSink = CometLoggingSink()
    static func track(_ event: CometAnalyticsEvent) { sink.send(event) }
}
