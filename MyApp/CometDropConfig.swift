import Foundation

/// Comet Secret Drop: the values a PM or merchandiser changes without touching a view. Dates, the title choice, the
/// event-name toggle, every string, asset names, editions and stores.
///
/// In the production app this is remote config / CMS. Here it's one value so every view reads from one place, and the
/// logic tests (CometDropTests/) can compile it on its own: keep this file Foundation-only.

// MARK: - Feature flag

enum CometDropFeature {
    /// On by default for prototyping. Turn it off with the launch argument `-cometDrop.enabled NO`
    /// (it lands in UserDefaults' argument domain, so nothing is persisted).
    static let flagKey = "cometDrop.enabled"
    static let defaultValue = true

    static var isEnabled: Bool {
        // `bool(forKey:)` also reads the "YES"/"true" strings a launch argument arrives as.
        UserDefaults.standard.object(forKey: flagKey) == nil ? defaultValue : UserDefaults.standard.bool(forKey: flagKey)
    }
}

// MARK: - Model

struct CometEdition: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let line: String
    /// Asset catalogue name. Today these are the supplied box photographs, not shoe photographs; swap the names here
    /// when shoe shots arrive.
    let image: String
}

struct CometStore: Identifiable, Hashable, Sendable {
    let id: String
    let city: String
    let area: String
}

enum CometHeroStyle: String, Sendable {
    case vault, photo
}

enum CometTitleOption: String, Sendable {
    /// "Comet X Marvel- Secret Drop"
    case a
    /// "Comet’s Avengers Doomsday Inspired Collection" (default until the title is confirmed)
    case b
}

struct CometDropConfig: Sendable {
    static let timeZone = TimeZone(identifier: "Asia/Kolkata")!

    /// A wall-clock time in India.
    static func ist(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, _ second: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
    }

    // Title and naming (open items 5 and 6)
    var titleOption: CometTitleOption = .b
    /// Shows "District Oddhours: Comet Edition" above the title.
    var showsEventName = false

    // Dates (Asia/Kolkata). The backend enforces them; the app only uses them to choose what to show.
    var bookingOpens = CometDropConfig.ist(2026, 11, 27, 20)
    var bookingCloses = CometDropConfig.ist(2026, 11, 30, 20)
    var eventStarts = CometDropConfig.ist(2026, 12, 1, 20)
    /// Not confirmed yet (open item 4). Until it is, "Ended" is a remote switch only.
    var eventEnds: Date? = nil

    var reserveAmount = 799

    // Imagery
    /// `.vault`: the 3D boxes (CometModels/*.glb) are the hero. `.photo`: the briefed header photograph instead.
    var heroStyle: CometHeroStyle = .vault
    /// `Copy of 14.jpg` (the briefed header) and `Copy of 3.jpg` show a seventh box, Captain America (Issue 05), while
    /// the copy says 6 pairs. Off: header is `Copy of 22.jpg` (exactly the six) and `Copy of 3` leaves the carousel.
    var usesSevenBoxImagery = false
    var headerImage: String { usesSevenBoxImagery ? "comet_header_seven" : "comet_header_six" }
    var carouselImages: [String] {
        usesSevenBoxImagery ? ["comet_carousel_16", "comet_header_six", "comet_carousel_3"] : ["comet_carousel_16", "comet_header_six"]
    }
    let endingImage = "comet_ending"
    let logoImage = "comet_logo_white"
    /// `Image from iOS.jpg` wasn't supplied; the sheet shows a labelled placeholder until it's added under this name.
    let sizeChartImage = "comet_size_chart"

    /// Screen 1 order.
    let editions: [CometEdition] = [
        CometEdition(id: "doom", name: "Doctor Doom Edition",
                     line: "Greatness doesn't ask for permission. Doom does not beg. Neither should you.", image: "comet_ed_doom"),
        CometEdition(id: "blackpanther", name: "Black Panther Edition",
                     line: "For those who keep one foot in tradition and the other in the future.", image: "comet_ed_blackpanther"),
        CometEdition(id: "loki", name: "Loki Edition",
                     line: "For anyone who loves doing the unexpected.", image: "comet_ed_loki"),
        CometEdition(id: "thor", name: "Thor Edition",
                     line: "For those who find their own way and have the courage to become who they truly are.", image: "comet_ed_thor"),
        CometEdition(id: "magneto", name: "Magneto Edition",
                     line: "For those who know the power of their presence and never blend in.", image: "comet_ed_magneto"),
        CometEdition(id: "fantasticfour", name: "Fantastic Four Edition",
                     line: "Defined by an incredible bond. For those who embrace what makes them different.", image: "comet_ed_fantasticfour"),
    ]

    /// Screen 2 order.
    let pdpOrder = ["doom", "fantasticfour", "loki", "magneto", "thor", "blackpanther"]

    let stores: [CometStore] = [
        CometStore(id: "blr", city: "Bangalore", area: "Indiranagar"),
        CometStore(id: "del", city: "Delhi", area: "Basant Lok"),
        CometStore(id: "bom", city: "Mumbai", area: "Linking Road"),
    ]

    /// UK sizes as listed in the brief. Used ONLY to seed the mock backend: the live size run, half sizes and stock
    /// must come from the inventory service.
    static let briefSizeRuns: [String: ClosedRange<Int>] = [
        "doom": 3...12, "fantasticfour": 3...12, "loki": 7...12, "magneto": 7...12, "thor": 3...12, "blackpanther": 3...12,
    ]

    var title: String { titleOption == .a ? CometCopy.titleA : CometCopy.titleB }
    var pdpEditions: [CometEdition] { pdpOrder.compactMap(edition) }
    func edition(_ id: String) -> CometEdition? { editions.first { $0.id == id } }
    func store(_ id: String) -> CometStore? { stores.first { $0.id == id } }

    static let standard = CometDropConfig()
}

// MARK: - Supplied copy (verbatim)

/// Copy exactly as supplied. The one intended edit is benefit 2: "unlock exclusive access to the exclusive launch event"
/// reads "unlock access to the exclusive launch event".
enum CometCopy {
    static let titleA = "Comet X Marvel- Secret Drop"
    static let titleB = "Comet’s Avengers Doomsday Inspired Collection"
    static let eventName = "District Oddhours: Comet Edition"

    static let description = "Get early access to 6 limited-edition Comet shoes, reserve your favourite for ₹799 and unlock entry to Comet's exclusive event on 1st December. Only 100 spots per city!"

    /// Each row is split once so the lead can be set in bold; joined, they are the supplied lines exactly.
    static let dateRows: [(lead: String, rest: String)] = [
        ("Book your shoe", " 27th November 8 PM - 30th November 8 PM"),
        ("Shoe Collection-", " 1st December 8 PM"),
        ("Where -", " Comet Stores - Bangalore (Indiranagar), Delhi (Basant Lok), Mumbai (Linking Road)"),
    ]

    static let howToTitle = "How to access the secret drop"
    static let howTo = [
        "Explore the exclusive secret drop on the District app and reserve your pair for ₹799.",
        "Show your QR at the store to enter and enjoy the exclusive event",
        "Complete your purchase, with ₹799 adjusted against the final price.",
        "Get an exclusive 15% discount on your selected shoe at the event.",
    ]

    static let collectionTitle = "Explore the collection"

    static let benefitsTitle = "District benefits"
    static let benefits = [
        "Get exclusive access to the Secret Drop and be among the first to preview all 6 limited-edition shoes before they drop.",
        "Reserve the pair you love for just ₹799, instead of paying the full price upfront, and unlock access to the exclusive launch event",
        "Make it a night to remember! Dive into Marvel trivia, show off your style at the Best Dressed contest, try your luck at exciting lucky draws, and enjoy much more.",
        "Enjoy an exclusive 15% Secret Drop discount on your pre-booked pair when you attend the event",
    ]

    static let faqs: [(q: String, a: String)] = [
        ("What is a Secret Drop?",
         "Comet’s Avengers Doomsday-inspired collection is available for early access exclusively on the District app, ahead of its official online launch. Reserve your preferred shoe for ₹799 at the special secret-drop price and unlock access to an exclusive event. Your reservation amount will be adjusted against your purchase at the store on 1st December, along with an additional 15% off on your selected shoe at the event. Access to the event and exclusive pricing is available only through the District app."),
        ("What is happening at District Oddhours: Comet Edition?",
         "Get ready for a night of all things Marvel! Get an exclusive first look at 6 legendary pairs from Comet’s Avengers Doomsday-inspired collection before anyone else. Test your Marvel knowledge with trivia, dress as your favourite Avenger for a chance to win exciting goodies, and enjoy an evening of snacks, superheroes and sneaker culture."),
        ("What can I expect at District Oddhours: Comet Edition?",
         "Customers can start queuing outside the store before 8 PM, with Comet customers (wearing Comet) receiving express entry and other attendees following the regular entry queue. Popcorn and Marvel trivia will keep you entertained while you wait. Entry begins at 8 PM, with priority access for Comet wearers."),
        ("What activities can I participate in at the event?",
         "Enjoy a Marvel-themed Best Dressed contest and lucky draw in-store. You can also complete your shoe purchase at the event on 1st December, with your District pre-booking amount adjusted against the final price."),
        ("What is Comet’s Avengers Doomsday-inspired Collection?",
         "A Marvel-inspired, limited-edition collection from Comet featuring 6 exclusive pairs. District users get early access to reserve their preferred pair before its official online launch."),
        ("What if I want to select a different shoe at the event?",
         "You may select another pair, subject to availability."),
    ]

    static let termsTitle = "T&C Details"
    static let terms = [
        "Spots are limited and allotted on a first-come, first-served basis.",
        "Entry is only for guests who have registered on District. Please show your QR code at the store to enter.",
        "The pre-booking amount is non-refundable in case of cancellation or failure to collect the reserved shoe.",
        "The pre-booking amount will be adjusted against the price of your selected pair when you pay the balance at the store on 1st December.",
        "The special Secret Drop discount is valid only on 1st December, at the event.",
        "Comet's Marvel: Avengers Doomsday is a limited-inventory drop. No returns or exchanges are permitted.",
        "If you wish to select a different shoe at the event instead of your pre-booked pair, you may do so, subject to availability.",
        "Entry is subject to store capacity. The organisers reserve the right to refuse or deny entry.",
        "Store and venue rules apply.",
        "All announcements will be made via the District app, District's social media pages and/or email, SMS or push notifications.",
        "Store staff and event organisers reserve the right to conduct security checks, including searches of guests and their belongings, at the entry point. Guests found violating event or store rules may be denied entry or asked to leave, even if they hold a valid QR code.",
        "Guests suspected of carrying items that may be used in an offensive or dangerous manner, or of engaging in illegal activities within the venue, may be subject to security checks.",
        "Guests in an inebriated state may be denied entry.",
        "Comet, District, and their respective agents, officers and employees shall not be held responsible for any injury, damage, theft, loss or costs incurred at the store or venue.",
    ]
    /// The refund rule, shown in plain view on both screens (it's T&C item 3).
    static var nonRefundable: String { terms[2] }

    static let closingLine = "6 legendary pairs. One night. Doors closed."

    static let pdpTitle = "Comet’s Avengers Doomsday Inspired Collection"
    static let pdpDescription = [
        "From the fearless to the unconventional, this is a collection inspired by the heroes who dare to be different and never settle for ordinary.",
        "Tell us which pair has your attention and get early access before the collection drops for everyone else. The countdown to something extraordinary starts now.",
    ]
    static let selectPreference = "Select your preference:"
}

// MARK: - New interface strings (pending approval)

/// Every string written for this feature rather than supplied. Listed for approval; nothing here states a price, size,
/// stock level, event detail or term that wasn't supplied.
enum CometUI {
    // Entry and navigation
    static let bannerEyebrow = "Secret Drop"
    static let bannerPill = "Explore"
    static let bannerHint = "Opens the Secret Drop"
    static let close = "Close"
    static let back = "Back"

    // Countdown
    static let opensIn = "Booking opens in"
    static let closesIn = "Booking closes in"
    static let doorsOpenIn = "Doors open in"
    static let doorsOpen = "The doors are open"
    static let ended = "This drop has ended"
    static let units = ["Days", "Hrs", "Mins", "Secs"]

    // Landing
    static let datesTitle = "Dates and stores"
    // Design labels (Figma "Updated 30 OCT")
    /// The hero strip. The design reads "100 spots only"; "per city" keeps it true to the brief.
    static let spotsStrip = "100 spots per city"
    static let howToEnter = "How to enter"
    static let admitOne = "Admit one"
    /// Ticket field label over the ₹799; "pre-booking amount" is the brief's own term (refund rule).
    static let preBooking = "Pre-booking"
    /// From the supplied "Where" line, singular: the landing shows the user's own city's store.
    static let cometStore = "Comet Store"
    /// VoiceOver line for the user's store, e.g. "Where - Comet Store, Basant Lok, Delhi".
    static func whereLine(_ s: CometStore) -> String { "Where - \(cometStore), \(s.area), \(s.city)" }
    static let exploreThe = "Explore the"
    static let stepTitles = ["Explore & reserve", "Show QR at store", "Complete purchase", "Get 15% extra off"]
    // Section eyebrows
    static let datesEyebrow = "When and where"
    static let howToEyebrow = "Four steps"
    static let benefitsEyebrow = "Only on District"
    static let helpEyebrow = "Good to know"
    static let scrollToReveal = "Keep scrolling to take each pair off the shelf, or tap a box."
    /// The numbers band: each figure is from the supplied copy (6 pairs, 1 night, 3 cities, 100 spots per city).
    static let stats: [(figure: String, label: String)] = [
        ("6", "Legendary pairs"), ("1", "Night"), ("3", "Cities"), ("100", "Spots per city"),
    ]
    static let faqTitle = "FAQs"
    static let tapToReveal = "Tap to reveal"
    static let revealAll = "Reveal all"
    static let sealed = "Sealed"
    static let choosePair = "Choose this pair"

    // Buttons
    static func reserve(_ amount: Int) -> String { "Reserve for \(rupees(amount))" }
    static let bookingClosed = "Booking closed"
    static let viewBooking = "View my booking"
    static let showQR = "Show my QR"
    static let offline = "You're offline"

    // Product page
    static let chooseStore = "Choose your store"
    static let chooseSize = "Select your size (UK)"
    static let sizeChart = "Size chart"
    static let pickPairFirst = "Select a pair to see sizes"
    static let soldOut = "Sold out"
    static let unavailable = "Unavailable"
    static let needPairStoreSize = "Select a pair, store and size to continue"
    static let needPairStore = "Select a pair and store to continue"
    static let alreadyReserved = "You've already reserved a pair"

    // Payment (test mode)
    static let testMode = "Test payment. No money moves."
    static let testOutcome = "Test outcome"
    static func pay(_ amount: Int) -> String { "Pay \(rupees(amount))" }
    static let paymentPending = "Payment pending"
    static let paymentPendingDetail = "We'll confirm your spot as soon as the payment goes through."
    static let checkStatus = "Check status"
    static let paymentFailed = "Payment failed. Please try again."
    static let paymentCancelled = "Payment cancelled."

    // Pass
    static let youreIn = "You're in"
    static let confirmed = "Confirmed"
    static let qrAfterPayment = "Your QR appears once the payment is confirmed."
    static let bookingID = "Booking ID"
    static let pair = "Pair"
    static let size = "Size"
    static let store = "Store"
    static func paid(_ amount: Int) -> String { "\(rupees(amount)) paid" }

    // Loading, errors, missing art
    static let loading = "Loading"
    static let tryAgain = "Try again"
    static let loadFailed = "We couldn't load the Secret Drop."
    static let offlineStale = "You're offline. Showing the last update."
    static let imageMissing = "Image missing"

    /// ₹ with Indian digit grouping (₹799, ₹1,999, ₹1,00,000).
    static func rupees(_ amount: Int) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_IN")
        f.numberStyle = .decimal
        return "₹" + (f.string(from: NSNumber(value: amount)) ?? String(amount))
    }

    static func message(for error: CometDropError) -> String {
        switch error {
        case .offline: "You're offline. Check your connection and try again."
        case .notOpenYet: "Booking hasn't opened yet."
        case .bookingClosed: "Booking has closed."
        case .storeSoldOut: "This store is sold out. Choose another store."
        case .editionUnavailable: "This pair is no longer available. Choose another pair."
        case .sizeUnavailable: "This size is no longer available. Choose another size."
        case .sizeRequired: "Select your size to continue."
        case .alreadyBooked: "You've already reserved a pair."
        case .unknownHold: "Something went wrong. Please try again."
        }
    }
}
