import SwiftUI

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive

// MARK: - Data

/// The signed-in shopper's profile. Prototype data.
enum ProfileData {
    static let photo = "pf_me"
    static var name: String { MallCatalog.shopperName }
    static let tag = "Wine & Dine Only"
    static let followers = "1.2k"
    static let following = "214"
    static let contact = "+91 98765 43210"

    struct Stat: Identifiable {
        var id: String { label }
        let value: String
        let label: String
    }

    static let stats = [Stat(value: "32", label: "OUTINGS"), Stat(value: "06", label: "HOTLISTS"), Stat(value: "18", label: "REVIEWS")]

    struct Interest: Identifiable {
        var id: String { title }
        let title: String
        let icon: String
        var iconSize: CGFloat = 20
        var glow = Color(hex: 0xFFC49A)
        /// Where the glow's left edge sits, from the chip's.
        var glowX: CGFloat = -24
        /// The first chip's glow sits behind its icon; the rest wash over theirs, as in Figma.
        var glowOnTop = true
        var mirrored = false
    }

    static let interests = [
        Interest(title: "North Indian", icon: "pf_int_northindian", glow: Color(hex: 0xFF9A9A), glowX: -22, glowOnTop: false),
        Interest(title: "Music", icon: "pf_int_music"),
        Interest(title: "Cricket", icon: "pf_int_cricket"),
        Interest(title: "Theme Park", icon: "pf_int_themepark"),
    ]
    /// Opens the second row, running off the left edge.
    static let leadInterest = Interest(title: "Dessert", icon: "pf_int_dessert", iconSize: 16)
    static let moreInterests = [
        Interest(title: "Badminton", icon: "pf_int_badminton", mirrored: true),
    ]

    enum VisitKind: String, CaseIterable, Identifiable {
        case all = "All", hubs = "Hubs", restaurants = "Restaurants", events = "Events", movies = "Movies"
        var id: String { rawValue }
    }

    struct Visit: Identifiable {
        var id: String { name }
        let name: String
        let place: String
        let image: String
        let kind: VisitKind
    }

    static let visits = [
        Visit(name: "DLF Emporio", place: "Vasant Kunj, Delhi", image: "hub_emporio", kind: .hubs),
        Visit(name: "Cyber Hub", place: "DLF Cyber City", image: "hub_cyber", kind: .hubs),
        Visit(name: "Ambience Mall", place: "DLF Phase 3", image: "hub_ambience", kind: .hubs),
        Visit(name: "32nd Avenue", place: "Sector 15, Gurugram", image: "hub_32nd", kind: .hubs),
        Visit(name: "The Big Chill Café", place: "Khan Market, Delhi", image: "hub_place_bigchill", kind: .restaurants),
        Visit(name: "The Drunken Botanist", place: "Cyber Hub", image: "hub_place_botanist", kind: .restaurants),
        Visit(name: "Zambar", place: "Ambience Mall", image: "hub_place_zambar", kind: .restaurants),
        Visit(name: "Sunday Flea", place: "Galleria Market", image: "hub_fly_flea", kind: .events),
        Visit(name: "iSkate Night", place: "Ambience Mall", image: "hub_fly_iskate", kind: .events),
        Visit(name: "Monsoon Mixtape", place: "DLF Promenade", image: "plan_concert_hero", kind: .movies),
    ]

    struct Community: Identifiable {
        var id: String { name }
        let name: String
        let image: String
    }

    static let communities = [
        Community(name: "Rolling Loud", image: "pf_comm_rollingloud"),
        Community(name: "Samay Raina: Still Alive", image: "pf_comm_samay"),
        Community(name: "Lollapalooza 2027", image: "pf_comm_lolla"),
        Community(name: "Shakira Feeding India", image: "pf_comm_shakira"),
    ]

    struct Review: Identifiable {
        var id: String { place }
        let place: String
        let area: String
        let rating: String
        let lead: String
        let highlight: String
        let tail: String
        let backPhoto: String
        let frontPhoto: String
        let badge: String
    }

    static let reviews = [
        Review(place: "Si Nonna’s - The Original", area: "Saket, Delhi", rating: "4.6", lead: "The ", highlight: "Mushroom pizza",
               tail: " was to die for, with an amazing smoky taste and the softest burrata.",
               backPhoto: "pf_rev_food_a", frontPhoto: "pf_rev_food_b", badge: "pf_rev_place"),
        Review(place: "The Big Chill Café", area: "Khan Market, Delhi", rating: "4.5", lead: "Their ", highlight: "four cheese pizza",
               tail: " is unreal, and the mud pie is worth the wait every single time.",
               backPhoto: "hub_place_bigchill", frontPhoto: "hub_place_pizza", badge: "hub_logo_bigchill"),
    ]
}

// MARK: - Shared pieces

private struct DashedUnderline: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.minX, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}

/// The small text button with a dashed underline ("See all", "Add").
private struct ProfileTextButton: View {
    let title: String
    var label: String? = nil

    var body: some View {
        Button {} label: {
            Text(title)
                .overlay(alignment: .bottom) {
                    DashedUnderline()
                        .stroke(M.textPrimary, style: StrokeStyle(lineWidth: R.stroke1Px, dash: [3, 2]))
                        .frame(height: R.stroke1Px)
                        .offset(y: 3)
                }
        }
        .buttonStyle(BackstageTextButtonStyle())
        .accessibilityLabel(label ?? title)
    }
}

private struct ProfileSectionHeader<Accessory: View>: View {
    let title: String
    var seeAll = true
    @ViewBuilder var accessory: () -> Accessory

    var body: some View {
        HStack(spacing: R.spacingSpace8) {
            Text(title)
                .backstageText(.hubTitle2)
                .foregroundStyle(M.textPrimary)
                .accessibilityAddTraits(.isHeader)
            accessory()
            Spacer(minLength: 0)
            if seeAll { ProfileTextButton(title: "See all", label: "See all \(title)") }
        }
        .frame(minHeight: 24)
        .padding(.horizontal, R.spacingSpace16)
    }
}

extension ProfileSectionHeader where Accessory == EmptyView {
    init(title: String, seeAll: Bool = true) {
        self.init(title: title, seeAll: seeAll) { EmptyView() }
    }
}

// MARK: - Menu

/// Everything under the header while it's the side menu.
struct ProfileMenuContent: View {
    private struct Row: Identifiable {
        var id: String { title }
        let icon: String
        let title: String
    }

    private let bookings = [Row(icon: "pf_ic_dining", title: "Table bookings"),
                            Row(icon: "pf_ic_movies", title: "Movie tickets"),
                            Row(icon: "pf_ic_events", title: "Event tickets")]

    var body: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace32) {
            Button {} label: {
                Image("pf_pass_banner")
                    .resizable()
                    .aspectRatio(555.0 / 104.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .accessibilityLabel("Become a District Pass holder at ₹999")
            }
            .buttonStyle(.plain)
            .padding(.horizontal, R.spacingSpace16)

            bookingsSection

            group("Vouchers", gap: R.spacingSpace16, [Row(icon: "pf_ic_vouchers", title: "Collected vouchers")])
            group("Payments", gap: R.spacingSpace16, [Row(icon: "pf_ic_bill", title: "Dining bill payments"),
                                                      Row(icon: "pf_ic_store_tx", title: "Store transactions"),
                                                      Row(icon: "pf_ic_money", title: "District Money"),
                                                      Row(icon: "pf_ic_gift", title: "Claim a Gift Card")])
            group("Feeding India", gap: R.spacingSpace16, [Row(icon: "pf_ic_receipt", title: "Get Feeding India receipt")])
            group("Manage", gap: R.spacingSpace20, [Row(icon: "pf_ic_bookmark", title: "Hotlists"),
                                                    Row(icon: "pf_ic_beenhere", title: "Been here"),
                                                    Row(icon: "pf_ic_reviews", title: "Your reviews"),
                                                    Row(icon: "pf_ic_payment", title: "Payment settings")])
            group("Support", gap: R.spacingSpace20, [Row(icon: "pf_ic_faq", title: "Frequently asked questions"),
                                                     Row(icon: "pf_ic_chat", title: "Chat with us"),
                                                     Row(icon: "pf_ic_feedback", title: "Share feedback")])
            group("More", gap: R.spacingSpace20, [Row(icon: "pf_ic_bell", title: "Notification settings"),
                                                  Row(icon: "pf_ic_user", title: "Account settings"),
                                                  Row(icon: "pf_ic_info", title: "About us")])

            Button {} label: {
                HStack(spacing: R.spacingSpace20) {
                    icon("pf_ic_signout")
                    Text("Logout")
                        .backstageText(.title4)
                        .foregroundStyle(M.textPrimary)
                    Spacer(minLength: 0)
                }
                .padding(R.spacingSpace16)
                .menuCard()
            }
            .buttonStyle(.plain)
            .padding(.horizontal, R.spacingSpace16)

            VStack(alignment: .leading, spacing: R.spacingSpace8) {
                VStack(alignment: .leading, spacing: 5.7) {
                    Image(decorative: "pf_logo").padding(.leading, 1.66)
                    Image(decorative: "pf_logo_subline")
                }
                .accessibilityElement()
                .accessibilityLabel("District by Zomato")
                Text("v1.7.1")
                    .backstageText(.hubLabel1)
                    .foregroundStyle(Color(hex: 0x545459))
            }
            .padding(.horizontal, R.spacingSpace16)
        }
    }

    private var bookingsSection: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace16) {
            sectionTitle("All Bookings").padding(.horizontal, R.spacingSpace16)
            ScrollView(.horizontal) {
                HStack(spacing: R.spacingSpace16) {
                    ForEach(bookings) { row in
                        Button {} label: {
                            VStack(alignment: .leading, spacing: R.spacingSpace16) {
                                icon(row.icon)
                                Text(row.title)
                                    .backstageText(.title4)
                                    .foregroundStyle(M.textPrimary)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, R.spacingSpace12)
                            .padding(.vertical, R.spacingSpace16)
                            .frame(minWidth: 96, alignment: .leading)
                            .menuCard()
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, R.spacingSpace16)
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
            .padding(.vertical, -4)
        }
    }

    private func group(_ title: String, gap: CGFloat, _ rows: [Row]) -> some View {
        VStack(alignment: .leading, spacing: R.spacingSpace16) {
            sectionTitle(title)
            VStack(spacing: gap) {
                ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                    if index > 0 {
                        Rectangle().fill(.white.opacity(0.04)).frame(height: R.stroke1Px)
                    }
                    Button {} label: {
                        HStack(spacing: R.spacingSpace16) {
                            icon(row.icon)
                            Text(row.title)
                                .backstageText(.title4)
                                .foregroundStyle(M.textPrimary)
                            Spacer(minLength: 0)
                            icon("pf_ic_chevron")
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, R.spacingSpace12)
            .padding(.vertical, R.spacingSpace20)
            .menuCard()
        }
        .padding(.horizontal, R.spacingSpace16)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .backstageText(.title3)
            .foregroundStyle(M.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }

    private func icon(_ name: String) -> some View {
        Image(decorative: name).frame(width: 24, height: 24)
    }
}

private extension View {
    func menuCard() -> some View {
        background(M.backgroundSecondary, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous)
                .strokeBorder(M.borderSubtle, lineWidth: R.strokeHalfPx))
            .shadow(color: .black.opacity(0.24), radius: 1.5, y: 2)
    }
}

// MARK: - Full profile

/// Everything under the header once the profile is open.
struct ProfileFullContent: View {
    var body: some View {
        VStack(spacing: R.spacingSpace40) {
            interests
            VStack(spacing: R.spacingSpace48) {
                ProfileVisitsSection()
                hotlists
                communities
                reviews
                personalInfo
            }
        }
    }

    // MARK: Interests

    /// Two staggered rows that open already scrolled, with the first chips running off the left edge as in Figma.
    private var interests: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                VStack(alignment: .interestRows, spacing: R.spacingSpace8) {
                    HStack(spacing: 6) {
                        ForEach(ProfileData.interests) { ProfileInterestChip(interest: $0) }
                    }
                    .alignmentGuide(.interestRows) { $0[.leading] + 119 }
                    HStack(spacing: 6) {
                        ProfileInterestChip(interest: ProfileData.leadInterest)
                        HStack(spacing: 6) {
                            ForEach(ProfileData.moreInterests) { ProfileInterestChip(interest: $0) }
                            editInterests
                        }
                        .alignmentGuide(.interestRows) { $0[.leading] }
                    }
                }
                .padding(.horizontal, R.spacingSpace16)
                .background(alignment: .leading) {
                    Color.clear
                        .frame(width: 1, height: 1)
                        .id("interestsStart")
                        .padding(.leading, R.spacingSpace16 + 55.91)
                }
            }
            .scrollIndicators(.hidden)
            .onAppear {
                var opening = Transaction()
                opening.disablesAnimations = true
                withTransaction(opening) { proxy.scrollTo("interestsStart", anchor: .leading) }
            }
        }
    }

    private var editInterests: some View {
        Button {} label: {
            HStack(spacing: 6) {
                Image(decorative: "pf_ic_pencil_small").frame(width: 16, height: 16)
                Text("Edit")
                    .backstageText(.label2)
                    .foregroundStyle(M.textPrimary)
            }
            .padding(.horizontal, R.spacingSpace12)
            .frame(height: 32)
            .background(M.surfaceTransparent, in: Capsule())
            .overlay(Capsule().strokeBorder(M.borderSubtle, style: StrokeStyle(lineWidth: R.stroke1Px, dash: [4, 4])))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Edit interests")
    }

    // MARK: Hotlists

    private var hotlists: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace16) {
            ProfileSectionHeader(title: "Hotlists") {
                Image(decorative: "pf_ic_flame")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 25)
                    .rotationEffect(.degrees(-5.98))
            }
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: R.spacingSpace16) {
                    hotlist("Cocktail Edit", stats: "1.3k views • 600 saves") { cocktailArt }
                    hotlist("Speakeasies I love", stats: "2.4k views • 402 saves") { speakeasyArt }
                }
                .padding(.horizontal, R.spacingSpace16)
            }
            .scrollIndicators(.hidden)
        }
    }

    private func hotlist<Art: View>(_ title: String, stats: String, @ViewBuilder art: () -> Art) -> some View {
        Button {} label: {
            VStack(alignment: .leading, spacing: R.spacingSpace8) {
                art()
                VStack(alignment: .leading, spacing: R.spacingSpace4) {
                    Text(title)
                        .backstageText(.title4)
                        .foregroundStyle(M.textPrimary)
                    Text(stats)
                        .backstageText(.label3)
                        .foregroundStyle(M.textTertiary)
                }
            }
            .frame(width: 180, alignment: .leading)
        }
        .buttonStyle(.plain)
    }

    private var cocktailArt: some View {
        Image(decorative: "pf_hot_cocktail")
            .resizable()
            .frame(width: 180, height: 132.35)
            .overlay(alignment: .top) {
                Text("By \(ProfileData.name)")
                    .font(.custom("PlayfairDisplayRoman-SemiBold", fixedSize: 12))
                    .foregroundStyle(Color(hex: 0xD21B33))
                    .offset(y: 99)
            }
            .clipShape(RoundedRectangle(cornerRadius: 17.2, style: .continuous))
    }

    private var speakeasyArt: some View {
        HStack(spacing: 4.5) {
            Image(decorative: "pf_hot_speakeasy_a")
                .resizable()
                .scaledToFill()
                .frame(width: 102, height: 132)
                .clipped()
                .overlay(LinearGradient(colors: [.black.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom))
            VStack(spacing: 3.3) {
                Image(decorative: "pf_hot_speakeasy_b")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 73.5, height: 67.7)
                    .clipped()
                Image(decorative: "pf_hot_speakeasy_c")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 73.5, height: 61)
                    .clipped()
            }
        }
        .frame(width: 180, height: 132)
        .clipShape(RoundedRectangle(cornerRadius: R.cornerRadiusCorner12, style: .continuous))
    }

    // MARK: Communities

    private var communities: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace16) {
            ProfileSectionHeader(title: "My Communities")
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: R.spacingSpace24) {
                    ForEach(ProfileData.communities) { community in
                        Button {} label: {
                            VStack(spacing: 6) {
                                Image(decorative: community.image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 72, height: 72)
                                    .clipShape(Circle())
                                    .overlay(Circle().strokeBorder(M.borderSubtle, lineWidth: R.stroke1Px))
                                Text(community.name)
                                    .backstageText(.label2)
                                    .foregroundStyle(M.textSecondary)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                    // Wider than the circle, into the gap, so "Lollapalooza" stays on one line.
                                    .frame(width: 92)
                            }
                            .frame(width: 73)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, R.spacingSpace16)
            }
            .scrollIndicators(.hidden)
        }
    }

    // MARK: Reviews

    private var reviews: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace16) {
            ProfileSectionHeader(title: "Reviews")
            ScrollView(.horizontal) {
                HStack(spacing: R.spacingSpace12) {
                    ForEach(ProfileData.reviews) { ProfileReviewCard(review: $0) }
                }
                .padding(.top, R.spacingSpace48)
                .padding(.horizontal, R.spacingSpace16)
            }
            .scrollIndicators(.hidden)
        }
    }

    // MARK: Personal info

    private var personalInfo: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace16) {
            VStack(alignment: .leading, spacing: R.spacingSpace4) {
                Text("Personal Info")
                    .backstageText(.title3)
                    .foregroundStyle(M.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("This information will not be shared with followers.")
                    .backstageText(.body3)
                    .foregroundStyle(M.textTertiary)
            }
            VStack(spacing: R.spacingSpace0) {
                infoRow("Contact") {
                    Text(ProfileData.contact)
                        .backstageText(.title4)
                        .foregroundStyle(M.textPrimary)
                }
                Rectangle().fill(M.borderSubtle).frame(height: R.stroke1Px)
                infoRow("Email") { ProfileTextButton(title: "Add", label: "Add email") }
                Rectangle().fill(M.borderSubtle).frame(height: R.stroke1Px)
                infoRow("Birthday") { ProfileTextButton(title: "Add", label: "Add birthday") }
            }
            .padding(.horizontal, R.spacingSpace16)
            .padding(.vertical, R.spacingSpace4)
            .background(M.surfaceTransparent, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous)
                .strokeBorder(M.borderSubtle, lineWidth: R.stroke1Px))
        }
        .padding(.horizontal, R.spacingSpace16)
    }

    private func infoRow<Value: View>(_ title: String, @ViewBuilder value: () -> Value) -> some View {
        HStack {
            Text(title)
                .backstageText(.hubBody2)
                .foregroundStyle(M.textSecondary)
            Spacer(minLength: R.spacingSpace8)
            value()
        }
        .frame(minHeight: 48)
    }
}

private extension HorizontalAlignment {
    /// Lines the second interest row up against the first at Figma's stagger.
    enum InterestRows: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[.leading] }
    }

    static let interestRows = HorizontalAlignment(InterestRows.self)
}

private struct ProfileInterestChip: View {
    let interest: ProfileData.Interest

    var body: some View {
        HStack(spacing: 5) {
            Image(decorative: interest.icon)
                .resizable()
                .scaledToFit()
                .frame(width: interest.iconSize, height: interest.iconSize)
                .scaleEffect(x: interest.mirrored ? -1 : 1)
            Text(interest.title)
                .backstageText(.label2)
                .foregroundStyle(M.textPrimary)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .frame(height: 32)
        .background(alignment: .leading) {
            if !interest.glowOnTop { glow }
        }
        .background(M.surfaceTransparent)
        .overlay(alignment: .leading) {
            if interest.glowOnTop { glow }
        }
        .clipShape(Capsule())
        // Figma's stroke: white at 16% on the left, gone by the right end.
        .overlay(Capsule().strokeBorder(LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0)],
                                                       startPoint: UnitPoint(x: 0.054, y: 0.5),
                                                       endPoint: UnitPoint(x: 0.865, y: 0.571)),
                                        lineWidth: R.stroke1Px))
    }

    private var glow: some View {
        Ellipse()
            .fill(interest.glow)
            .frame(width: 37, height: 24)
            .blur(radius: 18)
            .opacity(0.8)
            .offset(x: interest.glowX)
            .allowsHitTesting(false)
    }
}

// MARK: My visit

/// Polaroids pegged along a string, filtered by kind. Changing the filter sets the second card swinging, as in the prototype.
private struct ProfileVisitsSection: View {
    private static let cardWidth: CGFloat = 130
    private static let cardGap: CGFloat = 12
    private static let tilts: [Double] = [1.82, -0.79, 3.56, -1.4]

    @State private var filter: ProfileData.VisitKind = .hubs
    @State private var isPublic = true
    @State private var swing = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var visits: [ProfileData.Visit] {
        filter == .all ? ProfileData.visits : ProfileData.visits.filter { $0.kind == filter }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: R.spacingSpace12) {
            VStack(alignment: .leading, spacing: R.spacingSpace16) {
                ProfileSectionHeader(title: "My visit") { visibilityMenu }
                filters
            }
            cards
        }
        .onAppear { swing += 1 }
    }

    private var visibilityMenu: some View {
        Menu {
            Button("Public") { isPublic = true }
            Button("Private") { isPublic = false }
        } label: {
            HStack(spacing: R.spacingSpace4) {
                HStack(spacing: 3) {
                    if isPublic {
                        Image(decorative: "pf_ic_eye").frame(width: 12, height: 12)
                    } else {
                        Image(systemName: "eye.slash")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(M.textSecondary)
                            .frame(width: 12, height: 12)
                    }
                    Text(isPublic ? "Public" : "Private")
                        .backstageText(.label3)
                        .foregroundStyle(M.textSecondary)
                }
                Image(decorative: "pf_ic_caret_down").frame(width: 12, height: 12)
            }
            .padding(.horizontal, R.spacingSpace8)
            .padding(.vertical, R.spacingSpace4)
            .background(M.surfaceTransparent, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner8, style: .continuous)
                .strokeBorder(M.borderSubtle, lineWidth: R.stroke1Px))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Visits are \(isPublic ? "public" : "private")")
        .accessibilityHint("Changes who can see your visits")
    }

    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 10) {
                ForEach(ProfileData.VisitKind.allCases) { kind in
                    let selected = kind == filter
                    Button {
                        guard kind != filter else { return }
                        withAnimation(.snappy) { filter = kind }
                        swing += 1
                    } label: {
                        Text(kind.rawValue)
                            .backstageText(.hubLabel1)
                            .foregroundStyle(selected ? Color.white : M.textTertiary)
                            .padding(.horizontal, 11)
                            .frame(height: 34)
                            .background(M.surfaceTransparent, in: Capsule())
                            .overlay(Capsule().strokeBorder(.white.opacity(selected ? 0.5 : 0), lineWidth: R.stroke1Px))
                            .padding(.vertical, 5)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
                Text("Paddle Baddie")
                    .backstageText(.hubLabel1)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11)
                    .frame(height: 27)
                    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner8, style: .continuous))
            }
            .padding(.horizontal, R.spacingSpace16)
        }
        .scrollIndicators(.hidden)
        .padding(.vertical, -5)
    }

    private var cards: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Self.cardGap) {
                ForEach(Array(visits.enumerated()), id: \.element.id) { index, visit in
                    ProfileVisitCard(visit: visit, tilt: Self.tilts[index % Self.tilts.count],
                                     swing: index == 1 && !reduceMotion ? swing : 0)
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                }
            }
            .padding(.horizontal, R.spacingSpace16)
            .padding(.top, 6)
            .padding(.bottom, R.spacingSpace12)
            .overlay(alignment: .topLeading) {
                ProfileVisitString(count: visits.count, first: R.spacingSpace16 + Self.cardWidth / 2, step: Self.cardWidth + Self.cardGap)
                    .stroke(.white.opacity(0.16), lineWidth: R.stroke1Px)
                    .allowsHitTesting(false)
            }
        }
        .scrollIndicators(.hidden)
    }
}

/// The string the polaroids hang from, sagging a little between pegs and running off both ends.
private struct ProfileVisitString: Shape {
    let count: Int
    let first: CGFloat
    let step: CGFloat

    func path(in rect: CGRect) -> Path {
        Path { p in
            let pegY: CGFloat = 12
            p.move(to: CGPoint(x: -24, y: pegY + 12))
            p.addQuadCurve(to: CGPoint(x: first, y: pegY), control: CGPoint(x: first * 0.5, y: pegY + 12))
            var x = first
            for _ in 1..<max(count, 1) {
                p.addQuadCurve(to: CGPoint(x: x + step, y: pegY), control: CGPoint(x: x + step / 2, y: pegY + 9))
                x += step
            }
            p.addQuadCurve(to: CGPoint(x: x + step, y: pegY - 6), control: CGPoint(x: x + step / 2, y: pegY + 8))
        }
    }
}

private struct ProfileVisitCard: View {
    let visit: ProfileData.Visit
    let tilt: Double
    /// Each new value plays the swing.
    let swing: Int

    var body: some View {
        Button {} label: {
            VStack(alignment: .leading, spacing: 9) {
                Image(decorative: visit.image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 118, height: 115)
                    .clipShape(RoundedRectangle(cornerRadius: R.cornerRadiusCorner4, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(visit.name)
                        .backstageText(.title4)
                        .foregroundStyle(M.textPrimary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(visit.place)
                        .font(.custom("Figtree-SemiBold", fixedSize: 12))
                        .foregroundStyle(M.textSecondary)
                        .lineLimit(1)
                }
                .frame(width: 118, alignment: .leading)
            }
            .padding(.top, R.spacingSpace12)
            .padding(.horizontal, 6)
            .padding(.bottom, R.spacingSpace12)
            .frame(width: 130, height: 194, alignment: .top)
            .background(Color(hex: 0x262629), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(M.borderSubtle, lineWidth: R.stroke1Px))
            .overlay(alignment: .top) {
                Circle().fill(M.backgroundPrimary).frame(width: 8, height: 8).offset(y: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(visit.name), \(visit.place)")
        .keyframeAnimator(initialValue: 0.0, trigger: swing) { view, angle in
            view.rotationEffect(.radians(angle))
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(0.020944, duration: 0.8)
                CubicKeyframe(-0.017453, duration: 1.0)
                CubicKeyframe(0.011345, duration: 1.0)
                CubicKeyframe(-0.005236, duration: 1.0)
                CubicKeyframe(0, duration: 1.0)
            }
        }
        .rotationEffect(.degrees(tilt))
    }
}

// MARK: Reviews

/// The review card's outline: a rounded card with its top-right corner folded away.
private struct ProfileReviewOutline: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 0, y: 16))
            p.addCurve(to: CGPoint(x: 16, y: 0), control1: CGPoint(x: 0, y: 7.16), control2: CGPoint(x: 7.16, y: 0))
            p.addLine(to: CGPoint(x: 161.726, y: 0))
            p.addLine(to: CGPoint(x: 189.5, y: 17.654))
            p.addLine(to: CGPoint(x: 218, y: 34.495))
            p.addLine(to: CGPoint(x: 218, y: 207))
            p.addCurve(to: CGPoint(x: 202, y: 223), control1: CGPoint(x: 218, y: 215.837), control2: CGPoint(x: 210.837, y: 223))
            p.addLine(to: CGPoint(x: 16, y: 223))
            p.addCurve(to: CGPoint(x: 0, y: 207), control1: CGPoint(x: 7.16, y: 223), control2: CGPoint(x: 0, y: 215.837))
            p.closeSubpath()
        }
    }
}

/// The folded-over paper corner.
private struct ProfileReviewFold: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 30.427, y: 31.5))
            p.addCurve(to: CGPoint(x: 7, y: 3), control1: CGPoint(x: 27.764, y: 27.492), control2: CGPoint(x: 10.157, y: 8.667))
            p.addLine(to: CGPoint(x: 34.305, y: 19.206))
            p.addLine(to: CGPoint(x: 64.805, y: 36.706))
            p.addLine(to: CGPoint(x: 41.849, y: 45.491))
            p.addCurve(to: CGPoint(x: 36.556, y: 43.029), control1: CGPoint(x: 40.272, y: 46.094), control2: CGPoint(x: 37.239, y: 44.572))
            p.addCurve(to: CGPoint(x: 30.427, y: 31.5), control1: CGPoint(x: 34.970, y: 39.448), control2: CGPoint(x: 32.329, y: 34.362))
            p.closeSubpath()
        }
    }
}

private struct ProfileReviewCard: View {
    let review: ProfileData.Review

    var body: some View {
        Button {} label: {
            ZStack(alignment: .topLeading) {
                ProfileReviewOutline().fill(.white.opacity(0.08))
                ProfileReviewOutline().stroke(.white.opacity(0.08), lineWidth: R.stroke1Px)
                ProfileReviewFold()
                    .fill(.white.opacity(0.08))
                    .shadow(color: .black.opacity(0.16), radius: 3.5, y: 4)
                    .offset(x: 154.16, y: -1.44)

                photoStack.offset(x: 12, y: -48)

                VStack(alignment: .leading, spacing: R.spacingSpace0) {
                    HStack(spacing: R.spacingSpace8) {
                        Text(review.place)
                            .backstageText(.body3)
                            .foregroundStyle(M.textSecondary)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        ratingPill
                    }
                    Text(review.area)
                        .backstageText(.body3)
                        .foregroundStyle(M.textTertiary)
                }
                .frame(width: 192)
                .offset(x: 12, y: 69.5)

                reviewText
                    .frame(width: 194, alignment: .leading)
                    .offset(x: 12, y: 116)
            }
            .frame(width: 218, height: 223, alignment: .topLeading)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(review.place), \(review.area), rated \(review.rating). \(review.lead)\(review.highlight)\(review.tail)")
    }

    private var reviewText: some View {
        (Text(review.lead)
         + Text(review.highlight)
            .font(.custom("BeVietnamPro-Medium", fixedSize: 14))
            .foregroundStyle(LinearGradient(colors: [Color(hex: 0xF4E89A), Color(hex: 0xE96F49)], startPoint: .leading, endPoint: .trailing))
         + Text(review.tail))
            .backstageText(.hubBody2)
            .foregroundStyle(M.textSecondary)
            .lineLimit(4)
    }

    private var ratingPill: some View {
        HStack(spacing: 1.5) {
            Text(review.rating)
                .backstageText(.label3)
                .foregroundStyle(Color(hex: 0xF8F8F9))
            Image(decorative: "pf_ic_star").frame(width: 8.7, height: 8.7)
        }
        .padding(.horizontal, 3)
        .padding(.vertical, 1.5)
        .background(Color(hex: 0x007A45), in: RoundedRectangle(cornerRadius: 4.4, style: .continuous))
    }

    private var photoStack: some View {
        ZStack(alignment: .topLeading) {
            reviewPhoto(review.backPhoto).rotationEffect(.degrees(-5.77)).offset(x: 4, y: 4)
            reviewPhoto(review.frontPhoto).rotationEffect(.degrees(-2.78)).offset(x: 22, y: 13)
            Image(decorative: review.badge)
                .resizable()
                .scaledToFill()
                .frame(width: 38, height: 38)
                .clipShape(Circle())
                .padding(3)
                .background(Color(hex: 0x262629), in: Circle())
                .offset(x: 0, y: 66)
        }
        .frame(width: 110, height: 110, alignment: .topLeading)
    }

    private func reviewPhoto(_ name: String) -> some View {
        Image(decorative: name)
            .resizable()
            .scaledToFill()
            .frame(width: 86, height: 86)
            .clipShape(RoundedRectangle(cornerRadius: R.cornerRadiusCorner8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner8, style: .continuous).strokeBorder(.white, lineWidth: R.stroke1Px))
    }
}
