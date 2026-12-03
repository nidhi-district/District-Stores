// District Wrap (old "Your Year Out" story and 3D walk) is commented out.
// It was replaced by DistrictWrap.swift + DistrictWrap.html, rebuilt from scratch.
/*
import AVFoundation
import LinkPresentation
import Observation
import SwiftUI
import UIKit

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive

// MARK: - Data

/// Sample numbers for the prototype. The totals agree with each other: the verticals add up to `outings`, the months do too,
/// and the savings lines add up to `saved`.
enum YearOutData {
    struct Vertical: Identifiable {
        var id: String { name }
        let name: String
        let count: Int
        let color: Color
    }

    struct Saving: Identifiable {
        var id: String { name }
        let name: String
        let amount: Int
    }

    static let year = "2026"
    static var name: String { MallCatalog.shopperName }
    static let outings = 87
    static let tables = 38
    static let movies = 21
    static let movieHours = 47
    static let liveNights = 9
    static let usualSpot = "Bigg Chill Cafe"
    static let usualVisits = 9
    static let topEvent = "Neon Skies Live"
    static let topEventVenue = "Airia Mall, Gurgaon"
    static let hub = "DLF Emporio"
    static let hubArea = "Vasant Kunj, New Delhi"
    static let hubVisits = 14
    static let plusOne = "Aanya"
    static let plusOneCount = 23
    static let saved = 18_420
    static let ticketsSaved = 46
    static let persona = "The Plan Maker"
    static let percentile = 6
    static let city = "Delhi NCR"
    static let link = "https://www.district.in"

    static let mix = [
        Vertical(name: "Dining", count: 38, color: Y.coral),
        Vertical(name: "Movies", count: 21, color: Y.violet),
        Vertical(name: "Stores", count: 11, color: Y.teal),
        Vertical(name: "Events", count: 9, color: Y.gold),
        Vertical(name: "Activities", count: 5, color: Color(hex: 0xC56BD1)),
        Vertical(name: "Play", count: 3, color: Y.mint),
    ]

    /// January to November. December hasn't happened yet.
    static let months: [Int?] = [5, 6, 7, 8, 6, 7, 9, 8, 10, 9, 12, nil]

    static let savings = [
        Saving(name: "Dining", amount: 11_260),
        Saving(name: "Movies", amount: 3_180),
        Saving(name: "Stores", amount: 2_940),
        Saving(name: "Events", amount: 1_040),
    ]

    static func rupees(_ value: Int) -> String {
        "₹" + value.formatted(.number.locale(Locale(identifier: "en_IN")))
    }
}

// MARK: - Slides

enum YearOutSlide: Int, CaseIterable, Identifiable {
    case cover, outings, mix, dining, movies, events, hub, plusOne, saved, persona, ticket

    var id: Int { rawValue }

    var duration: Double {
        switch self {
        case .cover: 4
        case .mix, .movies, .saved: 6.5
        default: 5.5
        }
    }

    var accent: Color {
        switch self {
        case .cover, .outings, .movies, .events, .saved, .ticket: Y.acid
        case .mix, .plusOne: Y.pink
        case .dining: Y.gold
        case .hub: Y.mint
        case .persona: Y.lilac
        }
    }

    var spoken: String {
        typealias D = YearOutData
        return switch self {
        case .cover: "Your Year Out, \(D.year). Everywhere you went, on one ticket."
        case .outings: "You went out \(D.outings) times this year, about every 4 days. November was your busiest month, with 12 plans."
        case .mix: "Mostly, you ate. " + D.mix.map { "\($0.name) \($0.count)" }.joined(separator: ", ") + "."
        case .dining: "\(D.tables) tables booked. Your usual is \(D.usualSpot), \(D.usualVisits) visits."
        case .movies: "Row H, seat 7. \(D.movies) movies and \(D.movieHours) hours in your favourite seat."
        case .events: "\(D.liveNights) nights live. Your biggest was \(D.topEvent) at \(D.topEventVenue)."
        case .hub: "Your second home is \(D.hub), with \(D.hubVisits) visits."
        case .plusOne: "\(D.plusOne) came along \(D.plusOneCount) times. Your most-booked plus-one."
        case .saved: "You saved \(D.rupees(D.saved)) on District, about \(D.ticketsSaved) movie tickets."
        case .persona: "You're \(D.persona), in the top \(D.percentile) percent of people going out in \(D.city)."
        case .ticket: "\(D.name)'s Year Out ticket. \(D.outings) plans, \(D.tables) tables, \(D.movies) movies, \(D.liveNights) nights live, \(D.rupees(D.saved)) saved."
        }
    }

    /// The words that travel with the image when it's shared.
    var caption: String {
        typealias D = YearOutData
        let line = switch self {
        case .cover: "My \(D.year) on District, on one ticket."
        case .outings: "I went out \(D.outings) times in \(D.year)."
        case .mix: "\(D.tables) of my \(D.outings) plans this year were food. No regrets."
        case .dining: "\(D.tables) tables in \(D.year). They know my order now."
        case .movies: "\(D.movies) movies in \(D.year), always Row H, Seat 7."
        case .events: "\(D.liveNights) nights live in \(D.year)."
        case .hub: "\(D.hub) is officially my second home."
        case .plusOne: "Booked for two, \(D.plusOneCount) times this year."
        case .saved: "I saved \(D.rupees(D.saved)) going out in \(D.year)."
        case .persona: "Apparently I'm \(D.persona). Top \(D.percentile)% in \(D.city)."
        case .ticket: "My \(D.year), on one ticket: \(D.outings) plans, \(D.movies) movies, \(D.liveNights) nights live."
        }
        return "\(line) See your year on District: \(D.link)"
    }
}

// MARK: - Look

fileprivate enum Y {
    static let ink = Color(hex: 0x100A19)
    static let paper = Color(hex: 0xFAF4FF)
    static let violet = Color(hex: 0x906AFF)
    static let deep = Color(hex: 0x251044)
    static let lilac = Color(hex: 0xD5B9FF)
    static let acid = Color(hex: 0xDFFF51)
    static let pink = Color(hex: 0xFF79C5)
    static let coral = Color(hex: 0xFF856E)
    static let gold = Color(hex: 0xFFC35C)
    static let mint = Color(hex: 0x7CF7AB)
    static let teal = Color(hex: 0x58DED7)

    static let chrome = LinearGradient(
        stops: [
            .init(color: .white, location: 0), .init(color: lilac, location: 0.34),
            .init(color: Color(hex: 0x8E6BD0), location: 0.49), .init(color: Y.deep, location: 0.5),
            .init(color: Color(hex: 0xDCCEFB), location: 0.61), .init(color: .white, location: 0.88),
        ],
        startPoint: .top, endPoint: .bottom
    )

    static let foil = LinearGradient(
        colors: [Color(hex: 0xF5ECFD), Color(hex: 0xAFA1FF), Color(hex: 0xEEE9FF), Color(hex: 0xE8FCAB), Color(hex: 0xC0A3FF)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

private enum YearOut {
    /// Slides are drawn on one 9:16 canvas, scaled down to fit the screen and up to 1080×1920 for sharing.
    static let canvas = CGSize(width: 450, height: 800)
    static let exportScale: CGFloat = 2.4
    static let gutter: CGFloat = 32
}

private func anton(_ size: CGFloat) -> Font { .custom("Anton-Regular", fixedSize: size) }
private func vietnam(_ size: CGFloat, _ weight: String = "Medium") -> Font { .custom("BeVietnamPro-\(weight)", fixedSize: size) }

private struct Rise: ViewModifier {
    let on: Bool
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(on ? 1 : 0)
            .offset(y: on || reduceMotion ? 0 : 24)
            .animation(.spring(response: 0.6, dampingFraction: 0.84).delay(delay), value: on)
    }
}

private extension View {
    func rise(_ on: Bool, _ delay: Double = 0) -> some View { modifier(Rise(on: on, delay: delay)) }
}

/// Stacked poster type. Anton's line box is far taller than its capitals, so lines overlap their boxes to sit tight.
private struct PosterLines: View {
    let lines: [String]
    let size: CGFloat
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        VStack(alignment: alignment, spacing: -size * 0.44) {
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(anton(size))
                    .textCase(.uppercase)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
        }
        .padding(.vertical, -size * 0.18)
    }
}

private struct CountUp: View, Animatable {
    var value: Double
    var prefix = ""

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(prefix + Int(value.rounded()).formatted(.number.locale(Locale(identifier: "en_IN"))))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }
}

private struct Wordmark: View {
    var size: CGFloat = 22

    var body: some View {
        Text("district")
            .font(vietnam(size, "ExtraBold"))
            .tracking(-size * 0.04)
    }
}

private struct Photo: View {
    let name: String

    var body: some View {
        Color.clear
            .overlay { Image(decorative: name).resizable().scaledToFill() }
            .clipped()
    }
}

// MARK: - Ticket parts

/// A ticket: rounded corners with a half-circle bitten out of each side where the stub tears off.
private struct YearOutTicketShape: Shape {
    /// Where the tear sits, from the top, as a fraction of the height.
    var tear: CGFloat
    var corner: CGFloat = 18
    var notch: CGFloat = 14

    func path(in rect: CGRect) -> Path {
        let y = rect.minY + rect.height * tear
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + corner, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - corner, y: rect.minY))
        path.addArc(center: CGPoint(x: rect.maxX - corner, y: rect.minY + corner), radius: corner,
                    startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        path.addLine(to: CGPoint(x: rect.maxX, y: y - notch))
        path.addArc(center: CGPoint(x: rect.maxX, y: y), radius: notch,
                    startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - corner))
        path.addArc(center: CGPoint(x: rect.maxX - corner, y: rect.maxY - corner), radius: corner,
                    startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        path.addLine(to: CGPoint(x: rect.minX + corner, y: rect.maxY))
        path.addArc(center: CGPoint(x: rect.minX + corner, y: rect.maxY - corner), radius: corner,
                    startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        path.addLine(to: CGPoint(x: rect.minX, y: y + notch))
        path.addArc(center: CGPoint(x: rect.minX, y: y), radius: notch,
                    startAngle: .degrees(90), endAngle: .degrees(-90), clockwise: true)
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + corner))
        path.addArc(center: CGPoint(x: rect.minX + corner, y: rect.minY + corner), radius: corner,
                    startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        path.closeSubpath()
        return path
    }
}

private struct Perforation: View {
    let color: Color

    var body: some View {
        GeometryReader { geo in
            Path { path in
                path.move(to: CGPoint(x: 0, y: 1))
                path.addLine(to: CGPoint(x: geo.size.width, y: 1))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 8]))
        }
        .frame(height: 2)
    }
}

private struct Barcode: View {
    let color: Color
    private static let bars: [CGFloat] = [2, 1, 3, 1, 1, 2, 4, 1, 2, 2, 1, 3, 1, 1, 4, 2, 1, 2, 3, 1, 1, 2, 2, 4, 1, 3, 1, 2, 1, 1, 3, 2]

    var body: some View {
        Canvas { context, size in
            let total = Self.bars.reduce(0, +)
            let unit = size.width / total
            var x: CGFloat = 0
            for (index, bar) in Self.bars.enumerated() {
                if index.isMultiple(of: 2) {
                    context.fill(Path(CGRect(x: x, y: 0, width: bar * unit, height: size.height)), with: .color(color))
                }
                x += bar * unit
            }
        }
        .accessibilityHidden(true)
    }
}

private struct ReceiptShape: Shape {
    var tooth: CGFloat = 16

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: rect.origin)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        let count = max(Int((rect.width / tooth).rounded()), 1)
        let step = rect.width / CGFloat(count)
        for index in 0..<count {
            let right = rect.maxX - CGFloat(index) * step
            path.addLine(to: CGPoint(x: right - step / 2, y: rect.maxY - step / 2))
            path.addLine(to: CGPoint(x: right - step, y: rect.maxY))
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Poster artwork

/// Every chapter uses the same canvas for playback and for the exported poster.
struct YearOutSlideView: View {
    let slide: YearOutSlide
    var live = true
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var on: Bool { !live || shown || reduceMotion }

    var body: some View {
        ZStack {
            content
            HStack(alignment: .firstTextBaseline) {
                Wordmark(size: 18)
                Spacer()
                Text("YOUR YEAR OUT / \(YearOutData.year)").font(edition(12)).tracking(1.6)
            }
            .foregroundStyle(Y.paper)
            .padding(.horizontal, YearOut.gutter)
            .padding(.bottom, 24)
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(width: YearOut.canvas.width, height: YearOut.canvas.height)
        .background(Y.ink)
        .clipped()
        .task {
            guard live else { return }
            if !reduceMotion {
                try? await Task.sleep(for: .milliseconds(30))
            }
            guard !Task.isCancelled else { return }
            shown = true
        }
    }

    @ViewBuilder
    private var content: some View {
        switch slide {
        case .cover: CoverSlide(on: on)
        case .outings: OutingsSlide(on: on)
        case .mix: MixSlide(on: on)
        case .dining: DiningSlide(on: on)
        case .movies: MoviesSlide(on: on)
        case .events: EventsSlide(on: on)
        case .hub: HubSlide(on: on)
        case .plusOne: PlusOneSlide(on: on)
        case .saved: SavedSlide(on: on)
        case .persona: PersonaSlide(on: on)
        case .ticket: FinalTicketSlide(on: on)
        }
    }
}

private func edition(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold, design: .monospaced) }

private struct Chapter<Art: View, Content: View>: View {
    let tint: Color
    @ViewBuilder let art: Art
    @ViewBuilder let content: Content

    var body: some View {
        ZStack(alignment: .topLeading) {
            Y.ink
            RadialGradient(colors: [tint.opacity(0.32), Y.ink], center: .init(x: 0.75, y: 0.43),
                           startRadius: 30, endRadius: 480)
            art.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(.horizontal, YearOut.gutter)
                .padding(.top, 100)
                .padding(.bottom, 72)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(width: YearOut.canvas.width, height: YearOut.canvas.height)
        .foregroundStyle(Y.paper)
    }
}

private struct YearOutMarks: View {
    enum Pattern { case orbits, burst, grid, route }
    let pattern: Pattern
    let tint: Color

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let center = CGPoint(x: w * 0.55, y: h * 0.48)
            switch pattern {
            case .orbits:
                var ellipseContext = context
                ellipseContext.translateBy(x: center.x, y: center.y)
                ellipseContext.rotate(by: .degrees(-19))
                for index in 0..<15 {
                    let radius = CGFloat(index) * 14 + 142
                    let rect = CGRect(x: -radius, y: -radius * 0.66, width: radius * 2, height: radius * 1.32)
                    ellipseContext.stroke(Path(ellipseIn: rect), with: .color(tint.opacity(index % 4 == 0 ? 0.38 : 0.13)), lineWidth: 0.8)
                }
            case .burst:
                for index in 0..<72 {
                    let angle = CGFloat(index) * .pi / 36
                    let start = CGFloat(90 + (index * 37) % 140)
                    let end = CGFloat(300 + (index * 19) % 190)
                    let ray = Path { path in
                        path.move(to: CGPoint(x: center.x + cos(angle) * start, y: center.y + sin(angle) * start))
                        path.addLine(to: CGPoint(x: center.x + cos(angle) * end, y: center.y + sin(angle) * end))
                    }
                    context.stroke(ray, with: .color(tint.opacity(index % 6 == 0 ? 0.44 : 0.14)), lineWidth: 1)
                }
            case .grid:
                let horizon = h * 0.46
                let grid = Path { path in
                    for index in -12...12 {
                        path.move(to: CGPoint(x: center.x + CGFloat(index) * 11, y: horizon))
                        path.addLine(to: CGPoint(x: center.x + CGFloat(index) * 99, y: h))
                    }
                    for index in 0...14 {
                        let progress = pow(CGFloat(index) / 14, 1.8)
                        let y = horizon + (h - horizon) * progress
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: w, y: y))
                    }
                }
                context.stroke(grid, with: .color(tint.opacity(0.27)), lineWidth: 1)
            case .route:
                var map = context
                map.translateBy(x: w * 0.49, y: h * 0.55)
                map.rotate(by: .degrees(-27))
                for index in -9...9 {
                    let step = CGFloat(index) * 43
                    let street = Path { path in
                        path.move(to: CGPoint(x: step, y: -h))
                        path.addLine(to: CGPoint(x: step, y: h))
                        path.move(to: CGPoint(x: -w, y: step))
                        path.addLine(to: CGPoint(x: w, y: step))
                    }
                    map.stroke(street, with: .color(tint.opacity(index.isMultiple(of: 3) ? 0.34 : 0.15)), lineWidth: 0.8)
                }
            }

            for index in 0..<780 {
                let x = CGFloat((index * 11939 + 157) % 1009) / 1009 * w
                let y = CGFloat((index * index * 3121 + 97) % 1013) / 1013 * h
                let diameter: CGFloat = index.isMultiple(of: 13) ? 1.5 : 0.7
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: diameter, height: diameter)),
                             with: .color(Y.paper.opacity(0.22)))
            }
        }
    }
}

private struct Glint: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let points = (0..<8).map { index in
            let angle = CGFloat(index) * .pi / 4
            let radius: CGFloat = index.isMultiple(of: 2) ? 0.5 : 0.12
            return CGPoint(x: center.x + cos(angle) * rect.width * radius,
                           y: center.y + sin(angle) * rect.height * radius)
        }
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        return path
    }
}

private struct CoverSlide: View {
    let on: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            Photo(name: "yo_chrome")
                .scaleEffect(on ? 1 : 1.13)
                .animation(.easeOut(duration: 1.8), value: on)
            LinearGradient(stops: [.init(color: Y.ink.opacity(0.65), location: 0),
                                   .init(color: .clear, location: 0.57),
                                   .init(color: Y.ink.opacity(0.8), location: 1)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 0) {
                Text(YearOutData.year)
                    .font(edition(21)).tracking(5)
                    .foregroundStyle(Y.acid)
                    .rise(on)
                PosterLines(lines: ["Your", "Year Out"], size: 106)
                    .tracking(-2)
                    .foregroundStyle(Y.acid)
                    .shadow(color: Y.ink.opacity(0.75), radius: 14, y: 5)
                    .padding(.top, 20)
                    .rise(on, 0.1)
                Spacer()
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ADMIT ONE").font(edition(12)).tracking(2)
                        Text(YearOutData.name).font(vietnam(21, "ExtraBold")).lineLimit(1)
                    }
                    Spacer()
                    Barcode(color: Y.ink).frame(width: 93, height: 34)
                }
                .foregroundStyle(Y.ink)
                .padding(.horizontal, 24)
                .frame(height: 78)
                .background(Y.foil, in: YearOutTicketShape(tear: 0.63, corner: 9, notch: 7))
                .rotationEffect(.degrees(-4))
                .rise(on, 0.45)
            }
            .padding(.horizontal, YearOut.gutter)
            .padding(.top, 106)
            .padding(.bottom, 90)
        }
    }
}

private struct OutingsSlide: View {
    let on: Bool
    private let months = ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"]

    var body: some View {
        Chapter(tint: Y.violet) {
            YearOutMarks(pattern: .orbits, tint: Y.lilac)
            Glint().fill(Y.acid).frame(width: 56, height: 86).position(x: 360, y: 237)
            Glint().fill(Y.lilac).frame(width: 24, height: 37).position(x: 88, y: 300)
        } content: {
            Text("You went out")
                .font(vietnam(30, "Bold"))
                .rise(on)
            CountUp(value: on ? Double(YearOutData.outings) : 0)
                .font(anton(230))
                .tracking(-8)
                .foregroundStyle(Y.chrome)
                .shadow(color: Y.violet.opacity(0.9), radius: 25)
                .frame(maxWidth: .infinity)
                .frame(height: 257)
                .animation(.easeOut(duration: 1.0).delay(0.1), value: on)
            Text("times this year.")
                .font(vietnam(32, "ExtraBold"))
                .foregroundStyle(Y.acid)
                .rise(on, 0.38)
            Text("A new plan about every 4 days.")
                .font(vietnam(17))
                .padding(.top, 5)
                .rise(on, 0.48)
            Spacer(minLength: 12)
            chart
                .rise(on, 0.58)
        }
    }

    private var chart: some View {
        let peak = YearOutData.months.compactMap { $0 }.max() ?? 1
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("PLANS BY MONTH").font(edition(12)).tracking(1.4)
                Spacer()
                Text("NOV / \(peak)").font(edition(13)).foregroundStyle(Y.acid)
            }
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(months.indices, id: \.self) { index in
                    let count = YearOutData.months[index]
                    VStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(count == peak ? Y.acid : count == nil ? .clear : Y.lilac.opacity(0.58))
                            .overlay {
                                if count == nil {
                                    RoundedRectangle(cornerRadius: 2)
                                        .strokeBorder(Y.paper.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                                }
                            }
                            .frame(height: on ? 8 + 63 * CGFloat(count ?? 2) / CGFloat(peak) : 3)
                            .animation(.spring(response: 0.55, dampingFraction: 0.76).delay(0.55 + Double(index) * 0.04), value: on)
                        Text(months[index]).font(edition(12))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 96, alignment: .bottom)
        }
        .padding(14)
        .background(Y.ink.opacity(0.86), in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Y.lilac.opacity(0.45)) }
    }
}

private struct MixSlide: View {
    let on: Bool

    var body: some View {
        Chapter(tint: Y.pink) {
            YearOutMarks(pattern: .burst, tint: Y.pink)
        } content: {
            PosterLines(lines: ["Mostly,", "you ate."], size: 91)
                .foregroundStyle(Y.pink)
                .rise(on)
            Text("\(YearOutData.tables) of your plans ended at a table.")
                .font(vietnam(18, "SemiBold"))
                .padding(.top, 18)
                .rise(on, 0.12)
            Spacer(minLength: 8)
            HStack(spacing: 14) {
                record
                VStack(spacing: 10) {
                    ForEach(Array(YearOutData.mix.enumerated()), id: \.element.id) { index, vertical in
                        HStack(spacing: 7) {
                            Capsule().fill(vertical.color).frame(width: 5, height: 22)
                            Text(vertical.name).font(vietnam(15, "SemiBold"))
                            Spacer(minLength: 0)
                            Text("\(vertical.count)").font(edition(15))
                        }
                        .rise(on, 0.22 + Double(index) * 0.07)
                    }
                }
                .padding(12)
                .background(Y.ink.opacity(0.83), in: RoundedRectangle(cornerRadius: 9))
            }
            Spacer(minLength: 8)
        }
    }

    private var record: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(colors: [Y.ink, Y.deep, Y.lilac, Y.ink, Y.deep, Y.ink], center: .center))
            ForEach(0..<11) { index in
                Circle()
                    .inset(by: 6 + CGFloat(index) * 7)
                    .strokeBorder(Y.paper.opacity(index.isMultiple(of: 3) ? 0.28 : 0.12), lineWidth: 0.8)
            }
            recordTracks
                .rotationEffect(.degrees(on ? -90 : -185))
            Circle().fill(Y.foil).frame(width: 62, height: 62)
            Circle().fill(Y.ink).frame(width: 8, height: 8)
        }
        .frame(width: 208, height: 208)
        .rotation3DEffect(.degrees(on ? 0 : 46), axis: (x: 0.4, y: 1, z: 0))
        .scaleEffect(on ? 1 : 0.74)
        .shadow(color: Y.pink.opacity(0.4), radius: 18)
        .opacity(on ? 1 : 0)
        .animation(.spring(response: 0.65, dampingFraction: 0.76).delay(0.12), value: on)
    }

    private var recordTracks: some View {
        let total = Double(YearOutData.outings)
        return ZStack {
            ForEach(Array(YearOutData.mix.enumerated()), id: \.element.id) { index, entry in
                let from = Double(YearOutData.mix.prefix(index).reduce(0) { $0 + $1.count }) / total
                let to = from + Double(entry.count) / total
                Circle().inset(by: 20)
                    .trim(from: from + 0.005, to: to - 0.005)
                    .stroke(entry.color, lineWidth: 17)
            }
        }
    }
}

private struct DiningSlide: View {
    let on: Bool

    var body: some View {
        Chapter(tint: Y.coral) {
            YearOutMarks(pattern: .orbits, tint: Y.coral)
        } content: {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                CountUp(value: on ? Double(YearOutData.tables) : 0)
                    .font(anton(123))
                    .animation(.easeOut(duration: 0.9), value: on)
                Text("TABLES").font(anton(71)).lineLimit(1).minimumScaleFactor(0.6)
            }
            .foregroundStyle(Y.gold)
            .frame(height: 150, alignment: .leading)
            Text("At this point, they know your order.")
                .font(vietnam(17, "SemiBold"))
                .rise(on, 0.12)
            Spacer(minLength: 24)
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 6).fill(Y.pink)
                    .rotationEffect(.degrees(5))
                VStack(alignment: .leading, spacing: 0) {
                    Photo(name: "hub_place_bigchill").frame(height: 260)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("YOUR USUAL").font(edition(13)).tracking(2)
                        Text(YearOutData.usualSpot)
                            .font(vietnam(24, "ExtraBold")).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 13)
                    .frame(height: 68)
                }
                .foregroundStyle(Y.ink)
                .padding(9)
                .background(Y.paper, in: RoundedRectangle(cornerRadius: 6))
                .rotationEffect(.degrees(-5))
                .shadow(color: .black.opacity(0.5), radius: 12, y: 6)
                VStack(spacing: -6) {
                    Text("\(YearOutData.usualVisits)").font(anton(42))
                    Text("VISITS").font(edition(12))
                }
                .foregroundStyle(Y.ink)
                .frame(width: 91, height: 91)
                .background(Y.gold, in: Circle())
                .overlay { Circle().strokeBorder(Y.ink.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [2, 3])).padding(5) }
                .rotationEffect(.degrees(12))
                .offset(x: 8, y: -18)
                .rise(on, 0.52)
            }
            .frame(height: 346)
            .rise(on, 0.24)
            Spacer(minLength: 0)
        }
    }
}

private struct MoviesSlide: View {
    let on: Bool

    var body: some View {
        Chapter(tint: Y.violet) {
            YearOutMarks(pattern: .grid, tint: Y.violet)
        } content: {
            PosterLines(lines: ["Row H.", "Seat 7."], size: 82)
                .foregroundStyle(Y.acid)
                .rise(on)
            Text("\(YearOutData.movies) movies. \(YearOutData.movieHours) hours. One favourite seat.")
                .font(vietnam(17, "SemiBold"))
                .padding(.top, 16)
                .rise(on, 0.13)
            VStack(spacing: 9) {
                Photo(name: "yo_cinema")
                    .frame(height: 184)
                    .overlay(alignment: .topLeading) {
                        Text("H / 07").font(edition(16)).tracking(2)
                            .foregroundStyle(Y.ink)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Y.acid)
                            .padding(11)
                    }
                    .padding(.horizontal, 14)
                    .overlay(alignment: .leading) { sprockets }
                    .overlay(alignment: .trailing) { sprockets }
                seatMap
                    .padding(.vertical, 10)
            }
            .padding(7)
            .background(Y.ink, in: RoundedRectangle(cornerRadius: 9))
            .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(Y.lilac.opacity(0.52)) }
            .rotationEffect(.degrees(-2))
            .padding(.top, 23)
            .rise(on, 0.28)
        }
    }

    private var sprockets: some View {
        VStack(spacing: 8) {
            ForEach(0..<11) { _ in
                RoundedRectangle(cornerRadius: 1).fill(Y.lilac.opacity(0.6)).frame(width: 5, height: 8)
            }
        }
    }

    private var seatMap: some View {
        VStack(spacing: 4) {
            Capsule().fill(Y.lilac).frame(width: 148, height: 2).padding(.bottom, 4)
            ForEach(Array("ABCDEFGHI"), id: \.self) { row in
                HStack(spacing: 7) {
                    Text(String(row)).font(edition(9)).frame(width: 13)
                    ForEach(1...10, id: \.self) { number in
                        let selected = row == "H" && number == 7
                        RoundedRectangle(cornerRadius: 2)
                            .fill(selected ? Y.acid : Y.lilac.opacity(0.31))
                            .frame(width: 21, height: 9)
                            .scaleEffect(selected && on ? 1.4 : 1)
                            .shadow(color: selected ? Y.acid.opacity(0.75) : .clear, radius: 7)
                            .animation(.spring(response: 0.4, dampingFraction: 0.58).delay(0.68), value: on)
                    }
                }
            }
        }
    }
}

private struct EventsSlide: View {
    let on: Bool

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Photo(name: "yo_live")
                .scaleEffect(on ? 1 : 1.16)
                .animation(.easeOut(duration: 1.8), value: on)
            LinearGradient(stops: [.init(color: Y.ink.opacity(0.76), location: 0),
                                   .init(color: .clear, location: 0.28),
                                   .init(color: Y.ink.opacity(0.05), location: 0.39),
                                   .init(color: Y.ink.opacity(0.98), location: 0.81)],
                           startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 0) {
                waveform
                    .padding(.bottom, 16)
                PosterLines(lines: ["\(YearOutData.liveNights) nights", "live"], size: 104)
                    .foregroundStyle(Y.acid)
                    .shadow(color: Y.ink, radius: 9)
                    .rise(on, 0.08)
                Text("YOUR BIGGEST NIGHT").font(edition(13)).tracking(1.8)
                    .foregroundStyle(Y.pink)
                    .padding(.top, 22)
                    .rise(on, 0.26)
                Text(YearOutData.topEvent).font(vietnam(28, "ExtraBold"))
                    .padding(.top, 5)
                    .rise(on, 0.36)
                Text(YearOutData.topEventVenue).font(vietnam(17))
                    .rise(on, 0.44)
            }
            .foregroundStyle(Y.paper)
            .padding(.horizontal, YearOut.gutter)
            .padding(.bottom, 81)
        }
    }

    private var waveform: some View {
        HStack(spacing: 4) {
            ForEach(0..<44) { index in
                let envelope = sin(Double(index) / 43 * .pi)
                let gain = Double((index * 29 + 21) % 13) / 12
                Capsule().fill(index.isMultiple(of: 4) ? Y.acid : Y.pink)
                    .frame(height: on ? 4 + 38 * envelope * gain : 2)
                    .animation(.spring(response: 0.48, dampingFraction: 0.63).delay(0.1 + Double(index) * 0.012), value: on)
            }
        }
        .frame(height: 44)
    }
}

private struct HubSlide: View {
    let on: Bool

    var body: some View {
        Chapter(tint: Y.teal) {
            YearOutMarks(pattern: .route, tint: Y.teal)
        } content: {
            Text("Your second home")
                .font(vietnam(23, "Bold"))
                .rise(on)
            PosterLines(lines: ["DLF Emporio"], size: 74)
                .foregroundStyle(Y.mint)
                .padding(.top, 12)
                .rise(on, 0.08)
            Spacer(minLength: 20)
            ZStack(alignment: .bottomLeading) {
                Photo(name: "hub_emporio")
                    .frame(height: 306)
                    .overlay {
                        LinearGradient(colors: [.clear, Y.ink.opacity(0.86)], startPoint: .center, endPoint: .bottom)
                    }
                HStack(spacing: 7) {
                    Image(systemName: "mappin.circle.fill").foregroundStyle(Y.mint)
                    Text(YearOutData.hubArea).font(vietnam(14, "Bold"))
                }
                .padding(16)
            }
            .clipShape(RoundedRectangle(cornerRadius: 7))
            .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(Y.mint, lineWidth: 2) }
            .rotationEffect(.degrees(-4))
            .overlay(alignment: .topTrailing) { pin.offset(x: 9, y: -38) }
            .rise(on, 0.22)
            HStack(alignment: .firstTextBaseline, spacing: 9) {
                Text("\(YearOutData.hubVisits)").font(anton(49)).foregroundStyle(Y.mint)
                Text("visits").font(vietnam(22, "Bold"))
            }
            .padding(.top, 12)
            .rise(on, 0.36)
        }
    }

    private var pin: some View {
        Image(systemName: "mappin")
            .font(.system(size: 47, weight: .black))
            .foregroundStyle(Y.ink)
            .frame(width: 80, height: 80)
            .background(Y.mint, in: Circle())
            .overlay { Circle().strokeBorder(Y.ink.opacity(0.55), lineWidth: 1).padding(5) }
            .rotationEffect(.degrees(13))
            .shadow(color: Y.ink.opacity(0.75), radius: 9, y: 6)
    }
}

private struct PlusOneSlide: View {
    let on: Bool

    var body: some View {
        Chapter(tint: Y.pink) {
            YearOutMarks(pattern: .orbits, tint: Y.pink)
            Glint().fill(Y.pink).frame(width: 32, height: 53).position(x: 387, y: 242)
            Glint().fill(Y.acid).frame(width: 35, height: 52).position(x: 340, y: 505)
        } content: {
            Text("ADMIT TWO").font(edition(15)).tracking(3)
                .foregroundStyle(Y.pink)
                .rise(on)
            ZStack {
                pass(name: YearOutData.plusOne, initial: String(YearOutData.plusOne.prefix(1)), companion: true)
                    .rotationEffect(.degrees(on ? 12 : 0))
                    .offset(x: on ? 75 : 5, y: on ? 11 : 0)
                pass(name: "You", initial: String(YearOutData.name.prefix(1)), companion: false)
                    .rotationEffect(.degrees(on ? -12 : 0))
                    .offset(x: on ? -67 : 0, y: on ? -11 : 0)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 358)
            .scaleEffect(on ? 1 : 0.76)
            .opacity(on ? 1 : 0)
            .animation(.spring(response: 0.7, dampingFraction: 0.67).delay(0.13), value: on)
            PosterLines(lines: [YearOutData.plusOne, "came along"], size: 72)
                .foregroundStyle(Y.pink)
                .rise(on, 0.29)
            Text("\(YearOutData.plusOneCount) times. Your most-booked plus-one.")
                .font(vietnam(17, "SemiBold"))
                .padding(.top, 20)
                .rise(on, 0.43)
        }
    }

    private func pass(name: String, initial: String, companion: Bool) -> some View {
        VStack(spacing: 0) {
            Text(initial).font(anton(116)).frame(height: 183)
            Perforation(color: Y.ink.opacity(0.54)).padding(.horizontal, 14)
            HStack {
                if companion { Barcode(color: Y.ink).frame(width: 42, height: 28) }
                Text(name)
                    .font(vietnam(17, "ExtraBold"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, alignment: companion ? .trailing : .leading)
                if !companion { Barcode(color: Y.ink).frame(width: 42, height: 28) }
            }
            .padding(.horizontal, 14)
            .frame(height: 60)
        }
        .foregroundStyle(Y.ink)
        .frame(width: 169)
        .background(companion ? AnyShapeStyle(Y.foil) : AnyShapeStyle(Y.pink),
                    in: YearOutTicketShape(tear: 0.75, corner: 9, notch: 9))
        .shadow(color: Y.ink.opacity(0.68), radius: 15, y: 10)
    }
}

private struct SavedSlide: View {
    let on: Bool

    var body: some View {
        Chapter(tint: Y.mint) {
            YearOutMarks(pattern: .grid, tint: Y.mint)
        } content: {
            Text("You saved").font(vietnam(30, "Bold")).rise(on)
            CountUp(value: on ? Double(YearOutData.saved) : 0, prefix: "₹")
                .font(anton(112))
                .frame(height: 137, alignment: .leading)
                .foregroundStyle(Y.acid)
                .animation(.easeOut(duration: 1.05).delay(0.06), value: on)
            Text("That’s about \(YearOutData.ticketsSaved) movie tickets.")
                .font(vietnam(18, "SemiBold"))
                .rise(on, 0.4)
            Spacer(minLength: 16)
            receipt
                .rotationEffect(.degrees(-4))
                .background {
                    ReceiptShape().fill(Y.acid).rotationEffect(.degrees(4)).offset(x: 8, y: 4)
                }
                .rise(on, 0.46)
            Spacer(minLength: 5)
        }
    }

    private var receipt: some View {
        VStack(spacing: 13) {
            HStack {
                Wordmark(size: 20)
                Spacer()
                Text("JAN – NOV / \(YearOutData.year)").font(edition(12))
            }
            Perforation(color: Y.ink.opacity(0.54))
            ForEach(YearOutData.savings) { saving in
                HStack {
                    Text(saving.name)
                    Spacer()
                    Text(YearOutData.rupees(saving.amount))
                }
                .font(edition(17))
            }
            Perforation(color: Y.ink.opacity(0.54))
            HStack {
                Text("TOTAL").font(edition(17)).tracking(1)
                Spacer()
                Text(YearOutData.rupees(YearOutData.saved)).font(vietnam(23, "ExtraBold"))
            }
            Barcode(color: Y.ink).frame(height: 23)
        }
        .foregroundStyle(Y.ink)
        .padding(.horizontal, 21)
        .padding(.top, 17)
        .padding(.bottom, 27)
        .background(Y.paper, in: ReceiptShape(tooth: 13))
        .shadow(color: Y.ink.opacity(0.53), radius: 11, y: 7)
    }
}

private struct PersonaSlide: View {
    let on: Bool

    var body: some View {
        Chapter(tint: Y.violet) {
            YearOutMarks(pattern: .burst, tint: Y.lilac)
            Glint().fill(Y.acid).frame(width: 65, height: 100).position(x: 348, y: 245)
            Glint().fill(Y.pink).frame(width: 37, height: 52).position(x: 67, y: 567)
        } content: {
            Text("This year, you were")
                .font(vietnam(24, "Bold"))
                .rise(on)
            PosterLines(lines: ["The", "Plan", "Maker"], size: 126)
                .tracking(-1.8)
                .foregroundStyle(Y.chrome)
                .shadow(color: Y.deep, radius: 16, y: 6)
                .padding(.top, 19)
                .rise(on, 0.1)
            HStack(alignment: .bottom, spacing: 11) {
                Text("If there’s a group chat, you’re the one who booked.")
                    .font(vietnam(17, "Bold"))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 2)
                stamp
            }
            .padding(.top, 27)
            .rise(on, 0.32)
        }
    }

    private var stamp: some View {
        VStack(spacing: -5) {
            Text("TOP \(YearOutData.percentile)%").font(anton(30)).lineLimit(1)
            Text(YearOutData.city.uppercased()).font(edition(10))
        }
        .foregroundStyle(Y.ink)
        .frame(width: 118, height: 118)
        .background(Y.acid, in: Circle())
        .overlay { Circle().strokeBorder(Y.ink.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [2, 3])).padding(7) }
        .rotationEffect(.degrees(-12))
        .scaleEffect(on ? 1 : 1.55)
        .animation(.spring(response: 0.38, dampingFraction: 0.58).delay(0.56), value: on)
    }
}

private struct FinalTicketSlide: View {
    let on: Bool
    private let tear: CGFloat = 0.81
    private let ticketHeight: CGFloat = 596

    var body: some View {
        ZStack {
            Photo(name: "yo_chrome").overlay(Y.ink.opacity(0.34))
            ticket
                .rotationEffect(.degrees(on ? -3 : 7))
                .offset(y: on ? 13 : 95)
                .opacity(on ? 1 : 0)
                .animation(.spring(response: 0.72, dampingFraction: 0.73), value: on)
        }
    }

    private var ticket: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("ADMIT ONE").font(edition(13)).tracking(1.8)
                    Spacer()
                    Text(YearOutData.year).font(edition(16)).tracking(1.4)
                }
                PosterLines(lines: ["\(YearOutData.name)’s", "Year Out"], size: 72)
                    .padding(.top, 26)
                Text(YearOutData.persona.uppercased())
                    .font(edition(12)).tracking(1.2)
                    .foregroundStyle(Y.acid)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Y.ink, in: Capsule())
                    .padding(.top, 19)
                Spacer(minLength: 8)
                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 7) {
                    GridRow {
                        stat("\(YearOutData.outings)", "Plans")
                        stat("\(YearOutData.tables)", "Tables")
                        stat("\(YearOutData.movies)", "Movies")
                    }
                    GridRow {
                        stat("\(YearOutData.liveNights)", "Live nights")
                        stat("H7", "Seat")
                        stat("\(YearOutData.hubVisits)", "Hub visits")
                    }
                }
                Spacer(minLength: 8)
                HStack(alignment: .firstTextBaseline) {
                    Text("SAVED").font(edition(13)).tracking(1.5)
                    Spacer()
                    Text(YearOutData.rupees(YearOutData.saved)).font(anton(34))
                }
            }
            .padding(23)
            .frame(height: ticketHeight * tear)
            Perforation(color: Y.ink.opacity(0.57)).padding(.horizontal, 22)
            VStack(spacing: 10) {
                Barcode(color: Y.ink).frame(height: 46)
                HStack {
                    Wordmark(size: 16)
                    Spacer()
                    Text("district.in").font(edition(13))
                }
            }
            .padding(.horizontal, 23)
            .frame(maxHeight: .infinity)
        }
        .foregroundStyle(Y.ink)
        .frame(width: 358, height: ticketHeight)
        .background(Y.foil, in: YearOutTicketShape(tear: tear, corner: 13, notch: 12))
        .overlay { YearOutTicketShape(tear: tear, corner: 13, notch: 12).stroke(Y.paper.opacity(0.8), lineWidth: 1.6) }
        .shadow(color: Y.ink.opacity(0.8), radius: 24, y: 12)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: -5) {
            Text(value).font(anton(33))
            Text(label).font(vietnam(12, "Bold")).lineLimit(1)
        }
        .frame(width: 82, height: 62, alignment: .leading)
        .padding(.horizontal, 7)
        .background(Y.paper.opacity(0.44), in: RoundedRectangle(cornerRadius: 6))
    }
}

// MARK: - Home poster

/// How the story is opened from Home.
struct YearOutOpening: Identifiable {
    static let transitionID = "year-out"
    var id: String { Self.transitionID }

    @MainActor private static var launchHandled = false

    /// Debug builds accept `-openYearOut`, with `-yearOutSlide <n>`, `-yearOutHold` and `-yearOutShare`. True once per launch.
    @MainActor static func wantedAtLaunch() -> Bool {
        #if DEBUG
        guard !launchHandled, ProcessInfo.processInfo.arguments.contains("-openYearOut") else { return false }
        launchHandled = true
        return true
        #else
        return false
        #endif
    }
}

/// The closing poster on Home: a big two-tone ticket into the year's story.
struct YearOutPoster: View {
    let action: () -> Void
    private let tear: CGFloat = 0.72
    // District colors.
    private let ink = Color(hex: 0x131316)
    private let paper = Color(hex: 0xF7F7F7)
    private let lilac = Color(hex: 0xBCAEFE)

    var body: some View {
        Button(action: action) {
            Color.clear
                .aspectRatio(361.0 / 452.0, contentMode: .fit)
                .overlay {
                    GeometryReader { geo in
                        art(unit: geo.size.width / 361, height: geo.size.height)
                    }
                }
                .contentShape(YearOutTicketShape(tear: tear))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("Your Year Out \(YearOutData.year). See everywhere you went this year.")
        .accessibilityHint("Opens a walk through your year that you can share")
    }

    private func art(unit u: CGFloat, height: CGFloat) -> some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                Photo(name: "yo_home_walk")
                LinearGradient(colors: [ink.opacity(0.74), .clear, ink.opacity(0.69)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline) {
                        Wordmark(size: 19 * u)
                        Spacer()
                        Text("\(YearOutData.year) RECAP")
                            .font(edition(12 * u)).tracking(1.4 * u)
                            .padding(.horizontal, 9 * u)
                            .padding(.vertical, 5 * u)
                            .background(ink.opacity(0.72), in: Capsule())
                    }
                    Spacer(minLength: 0)
                    PosterLines(lines: ["Your", "Year Out"], size: 68 * u)
                        .tracking(-1.8 * u)
                        .foregroundStyle(lilac)
                        .shadow(color: ink, radius: 8 * u, y: 3 * u)
                    HStack {
                        Text("\(YearOutData.outings) plans, all yours")
                            .font(vietnam(13 * u, "Bold"))
                            .padding(.horizontal, 9 * u)
                            .padding(.vertical, 6 * u)
                            .background(ink.opacity(0.78), in: Capsule())
                        Spacer()
                        Glint().fill(lilac).frame(width: 29 * u, height: 33 * u)
                    }
                    .padding(.top, 13 * u)
                }
                .foregroundStyle(paper)
                .padding(21 * u)
            }
            .frame(height: height * tear)
            .overlay(alignment: .bottom) {
                Perforation(color: lilac.opacity(0.8)).padding(.horizontal, 22 * u)
            }
            HStack(spacing: 14 * u) {
                VStack(alignment: .leading, spacing: 5 * u) {
                    Text("ADMIT ONE").font(edition(11 * u)).tracking(1.4 * u)
                    HStack(spacing: 8 * u) {
                        Text("See your year")
                            .font(vietnam(19 * u, "ExtraBold")).lineLimit(1).minimumScaleFactor(0.8)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 15 * u, weight: .bold))
                    }
                }
                Spacer(minLength: 0)
                Barcode(color: ink)
                    .frame(width: 104 * u, height: 53 * u)
            }
            .foregroundStyle(ink)
            .padding(.horizontal, 21 * u)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(paper)
        }
        .clipShape(YearOutTicketShape(tear: tear, corner: 16 * u, notch: 13 * u))
        .overlay {
            YearOutTicketShape(tear: tear, corner: 16 * u, notch: 13 * u)
                .stroke(lilac.opacity(0.56), lineWidth: 1)
        }
    }
}

// MARK: - Story player

@MainActor @Observable
private final class YearOutClock {
    var fraction: Double = 0
}

/// The full-screen story: tap the right to go on and the left to go back, hold to pause, pull down to close.
struct YearOutStoryView: View {
    let onClose: () -> Void

    @State private var index = YearOutStoryView.launchSlide
    @State private var clock = YearOutClock()
    @State private var audio = YearOutAudio()
    @AppStorage("yearOutSoundEnabled") private var soundEnabled = true
    @State private var holding = false
    @State private var dragY: CGFloat = 0
    @State private var pressStart: Date?
    @State private var holdTask: Task<Void, Never>?
    @State private var share: YearOutShare?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let barHeight: CGFloat = 68
    private var slides: [YearOutSlide] { YearOutSlide.allCases }
    private var slide: YearOutSlide { slides[index] }
    private var isLast: Bool { index == slides.count - 1 }

    /// VoiceOver users move at their own pace, so nothing advances by itself for them.
    private var running: Bool {
        !holding && share == nil && scenePhase == .active && !voiceOver && !isLast && dragY == 0 && !Self.holdsSlide
    }

    private var audioState: AudioState {
        AudioState(slide: slide, playing: soundEnabled && !holding && share == nil && scenePhase == .active && dragY == 0)
    }

    private struct AudioState: Equatable {
        let slide: YearOutSlide
        let playing: Bool
    }

    private struct ClockKey: Hashable {
        let index: Int
        let running: Bool
    }

    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width, (geo.size.height - Self.barHeight) * 9 / 16, YearOut.canvas.width)
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                card(width: width, height: width * 16 / 9)
                bottomBar
                    .frame(width: width, height: Self.barHeight)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
            .offset(y: dragY * 0.7)
            .scaleEffect(reduceMotion ? 1 : 1 - min(dragY / 2400, 0.08))
        }
        .background(Color.black.opacity(1 - min(dragY / 700, 0.45)).ignoresSafeArea())
        .presentationBackground(.clear)
        .statusBarHidden(!voiceOver)
        .task(id: ClockKey(index: index, running: running)) { await tick() }
        .onChange(of: audioState, initial: true) { _, state in
            audio.update(slide: state.slide, playing: state.playing, quiet: voiceOver)
        }
        .onChange(of: voiceOver) { _, enabled in audio.setQuiet(enabled) }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { note in
            audio.handleInterruption(note, slide: slide, playing: audioState.playing, quiet: voiceOver)
        }
        .onDisappear {
            holdTask?.cancel()
            audio.stop()
        }
        .sensoryFeedback(.selection, trigger: index)
        .sheet(item: $share) { item in
            YearOutShareSheet(item: item)
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
        .onAppear {
            if isLast { clock.fraction = 1 }
            openDebugShare()
        }
    }

    // MARK: Card

    private func card(width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .top) {
            ZStack {
                YearOutSlideView(slide: slide)
                    .id(slide)
                    .transition(.opacity)
            }
            .frame(width: YearOut.canvas.width, height: YearOut.canvas.height)
            .scaleEffect(width / YearOut.canvas.width, anchor: .topLeading)
            .frame(width: width, height: height, alignment: .topLeading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(slide.spoken)
            .accessibilityValue("Story \(index + 1) of \(slides.count)")
            .accessibilityAddTraits(.isImage)
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: go(to: index + 1)
                case .decrement: go(to: index - 1)
                @unknown default: break
                }
            }

            Color.clear
                .contentShape(Rectangle())
                .gesture(press(width: width))
                .accessibilityHidden(true)

            chrome
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous))
    }

    private var chrome: some View {
        VStack(spacing: R.spacingSpace8) {
            YearOutBars(count: slides.count, index: index, clock: clock, color: slide.accent)
                .accessibilityHidden(true)
            HStack {
                Text("Your Year Out")
                    .font(vietnam(13, "Bold"))
                    .foregroundStyle(Y.paper)
                    .accessibilityHidden(true)
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Y.paper)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.trailing, -12)
                .accessibilityLabel("Close")
            }
            .frame(height: 36)
        }
        .padding(.horizontal, R.spacingSpace12)
        .padding(.top, R.spacingSpace12)
        .opacity(holding ? 0 : 1)
        .animation(.easeOut(duration: 0.16), value: holding)
        .animation(.easeOut(duration: 0.2), value: index)
    }

    // MARK: Bottom bar

    private var bottomBar: some View {
        HStack(spacing: R.spacingSpace12) {
            Button {
                soundEnabled.toggle()
            } label: {
                Image(systemName: soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(soundEnabled ? slide.accent : Y.paper)
                    .frame(width: 48, height: 48)
                    .background(Y.paper.opacity(0.14), in: Circle())
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(soundEnabled ? "Mute sound" : "Unmute sound")
            if isLast {
                Button { go(to: 0) } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(M.hubPureWhite)
                        .frame(width: 48, height: 48)
                        .background(M.hubPureWhite.opacity(0.14), in: Circle())
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Replay")
                .transition(.scale.combined(with: .opacity))
            }
            Button(action: shareCurrent) {
                HStack(spacing: R.spacingSpace8) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                    Text(isLast ? "Share your year" : "Share this story")
                        .font(vietnam(16, "SemiBold"))
                }
                .foregroundStyle(isLast ? Y.ink : Y.paper)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(isLast ? Y.acid : Y.paper.opacity(0.14), in: Capsule())
            }
            .buttonStyle(PressableStyle())
        }
        .padding(.horizontal, R.spacingSpace12)
        .animation(.snappy(duration: 0.25), value: isLast)
    }

    // MARK: Moving

    private func tick() async {
        guard running else { return }
        var last = ContinuousClock.now
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(33))
            guard !Task.isCancelled else { return }
            let now = ContinuousClock.now
            let step = last.duration(to: now).components
            last = now
            let seconds = Double(step.seconds) + Double(step.attoseconds) / 1e18
            clock.fraction = min(clock.fraction + seconds / slide.duration, 1)
            if clock.fraction >= 1 {
                go(to: index + 1)
                return
            }
        }
    }

    private func go(to target: Int) {
        let next = min(max(target, 0), slides.count - 1)
        clock.fraction = next == slides.count - 1 ? 1 : 0
        guard next != index else { return }
        withAnimation(.easeInOut(duration: reduceMotion ? 0.12 : 0.24)) { index = next }
    }

    private func press(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                if pressStart == nil {
                    pressStart = .now
                    holdTask = Task {
                        try? await Task.sleep(for: .milliseconds(180))
                        guard !Task.isCancelled else { return }
                        holding = true
                    }
                }
                let move = value.translation
                if move.height > 0, move.height > abs(move.width) { dragY = move.height }
            }
            .onEnded { value in
                holdTask?.cancel()
                let quick = Date.now.timeIntervalSince(pressStart ?? .now) < 0.25
                let still = hypot(value.translation.width, value.translation.height) < 10
                pressStart = nil
                holding = false
                if value.translation.height > 130 || value.predictedEndTranslation.height > 340 {
                    close()
                    return
                }
                withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) { dragY = 0 }
                if quick && still { go(to: value.location.x < width * 0.3 ? index - 1 : index + 1) }
            }
    }

    private func close() {
        audio.stop()
        onClose()
    }

    // MARK: Sharing

    private func shareCurrent() {
        guard let image = YearOutExport.image(for: slide) else { return }
        share = YearOutShare(image: image, title: "My \(YearOutData.year) on District", caption: slide.caption)
    }

    private func openDebugShare() {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-yearOutShare") else { return }
        if let image = YearOutExport.image(for: slide), let data = image.pngData() {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("year-out-\(index).png")
            try? data.write(to: url)
        }
        shareCurrent()
        #endif
    }

    // MARK: Debug launch arguments

    private static var launchSlide: Int {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-yearOutSlide"), i + 1 < args.count, let value = Int(args[i + 1]) {
            return min(max(value, 0), YearOutSlide.allCases.count - 1)
        }
        #endif
        return 0
    }

    private static var holdsSlide: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-yearOutHold")
        #else
        return false
        #endif
    }
}

private struct YearOutBars: View {
    let count: Int
    let index: Int
    let clock: YearOutClock
    let color: Color

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<count, id: \.self) { item in
                GeometryReader { geo in
                    Capsule()
                        .fill(color.opacity(0.3))
                        .overlay(alignment: .leading) {
                            Capsule()
                                .fill(color)
                                .frame(width: geo.size.width * fill(item))
                        }
                }
            }
        }
        .frame(height: 3)
    }

    private func fill(_ item: Int) -> CGFloat {
        if item < index { return 1 }
        return item == index ? CGFloat(clock.fraction) : 0
    }
}

// MARK: - Story audio

@MainActor
private final class YearOutAudio {
    private enum Cue: String {
        case open = "yo_cue_open"
        case cut = "yo_cue_cut"
        case finale = "yo_cue_final"

        init(slide: YearOutSlide) {
            switch slide {
            case .cover: self = .open
            case .ticket: self = .finale
            default: self = .cut
            }
        }
    }

    private let session = AVAudioSession.sharedInstance()
    private var bed: AVAudioPlayer?
    private var cues: [Cue: AVAudioPlayer] = [:]
    private var currentCue: AVAudioPlayer?
    private var lastSlide: YearOutSlide?
    private var interrupted = false

    func update(slide: YearOutSlide, playing: Bool, quiet: Bool) {
        guard playing, !interrupted else {
            bed?.pause()
            currentCue?.pause()
            return
        }

        if bed == nil {
            try? session.setCategory(.ambient)
            bed = player(named: "yo_soundtrack")
            bed?.numberOfLoops = -1
        }
        setQuiet(quiet)

        let changedSlide = lastSlide != slide
        if slide == .cover, changedSlide {
            bed?.currentTime = 0
        }
        if bed?.isPlaying != true {
            try? session.setActive(true)
        }
        if slide == .ticket {
            bed?.pause()
        } else if bed?.isPlaying == false {
            bed?.play()
        }

        if changedSlide {
            lastSlide = slide
            currentCue?.stop()
            let cue = Cue(slide: slide)
            let next = cues[cue] ?? player(named: cue.rawValue)
            cues[cue] = next
            currentCue = next
            next?.enableRate = true
            next?.rate = cue == .cut ? 0.94 + Float(slide.rawValue % 4) * 0.07 : 1
            next?.currentTime = 0
            setQuiet(quiet)
            next?.play()
        } else if let cue = currentCue, !cue.isPlaying, cue.currentTime > 0, cue.currentTime < cue.duration {
            cue.play()
        }
    }

    func setQuiet(_ quiet: Bool) {
        bed?.volume = quiet ? 0.12 : 0.52
        currentCue?.volume = quiet ? 0.13 : 0.38
    }

    func handleInterruption(_ note: Notification, slide: YearOutSlide, playing: Bool, quiet: Bool) {
        guard let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
              let event = AVAudioSession.InterruptionType(rawValue: type) else { return }
        switch event {
        case .began:
            interrupted = true
            update(slide: slide, playing: false, quiet: quiet)
        case .ended:
            interrupted = false
            let options = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            if AVAudioSession.InterruptionOptions(rawValue: options).contains(.shouldResume) {
                update(slide: slide, playing: playing, quiet: quiet)
            }
        @unknown default:
            break
        }
    }

    func stop() {
        bed?.stop()
        currentCue?.stop()
        lastSlide = nil
        currentCue = nil
    }

    private func player(named name: String) -> AVAudioPlayer? {
        guard let asset = NSDataAsset(name: name),
              let player = try? AVAudioPlayer(data: asset.data, fileTypeHint: AVFileType.wav.rawValue) else { return nil }
        player.prepareToPlay()
        return player
    }
}

// MARK: - Sharing

private enum YearOutExport {
    /// The settled slide as a 1080×1920 image, the size Instagram, WhatsApp and Snapchat stories expect.
    @MainActor
    static func image(for slide: YearOutSlide) -> UIImage? {
        let renderer = ImageRenderer(content: YearOutSlideView(slide: slide, live: false)
            .environment(\.colorScheme, .dark))
        renderer.proposedSize = ProposedViewSize(YearOut.canvas)
        renderer.scale = YearOut.exportScale
        renderer.isOpaque = true
        return renderer.uiImage
    }
}

private struct YearOutShare: Identifiable {
    let id = UUID()
    let image: UIImage
    let title: String
    let caption: String
}

/// Gives the share sheet the picture itself, with a proper title and thumbnail at the top of the sheet.
private final class YearOutImageSource: NSObject, UIActivityItemSource {
    private let image: UIImage
    private let title: String

    init(image: UIImage, title: String) {
        self.image = image
        self.title = title
    }

    func activityViewControllerPlaceholderItem(_ controller: UIActivityViewController) -> Any { image }

    func activityViewController(_ controller: UIActivityViewController,
                                itemForActivityType activityType: UIActivity.ActivityType?) -> Any? { image }

    func activityViewControllerLinkMetadata(_ controller: UIActivityViewController) -> LPLinkMetadata? {
        let metadata = LPLinkMetadata()
        metadata.title = title
        metadata.imageProvider = NSItemProvider(object: image)
        metadata.iconProvider = NSItemProvider(object: image)
        return metadata
    }
}

private struct YearOutShareSheet: UIViewControllerRepresentable {
    let item: YearOutShare

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [YearOutImageSource(image: item.image, title: item.title), item.caption],
                                 applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

#Preview("Poster") {
    YearOutPoster {}
        .padding(16)
        .background(Color.black)
}

#Preview("Story") {
    YearOutStoryView {}
}

*/
