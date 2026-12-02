import SwiftUI

/// "Dates and stores" as one compact horizontal ticket. The body holds the two dates side by side and, under them,
/// the one store in the user's city. A perforation runs down to a stub on the right with the pre-booking amount.
/// The refund rule sits under the ticket. Each field reads to VoiceOver as a full sentence.
struct CometVenueTicket: View {
    @Environment(CometDropStore.self) private var store

    private static let stubWidth: CGFloat = 92
    private static let rule = CometGreen.accent.opacity(0.14)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 0) {
                main
                perforation
                stub.frame(width: Self.stubWidth)
            }
            .fixedSize(horizontal: false, vertical: true)
            .background(CometTicketShape(cut: Self.stubWidth).fill(fill))
            .overlay(CometTicketShape(cut: Self.stubWidth).stroke(edge, lineWidth: 1))
            .shadow(color: CometGreen.accent.opacity(0.12), radius: 20, y: 6)

            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "info.circle").font(.system(size: 11)).padding(.top, 2).accessibilityHidden(true)
                Text(CometCopy.nonRefundable).font(CometType.small).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(CometGreen.tertiary)
            .padding(.horizontal, 4)
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, 20)
    }

    private var fill: LinearGradient {
        LinearGradient(colors: [Color(rgba: 0x1E2B1BFF), Color(rgba: 0x161A15FF)], startPoint: .top, endPoint: .bottom)
    }

    private var edge: LinearGradient {
        LinearGradient(colors: [CometGreen.accent.opacity(0.35), CometGreen.accent.opacity(0.1)], startPoint: .top, endPoint: .bottom)
    }

    // MARK: Body: when + where

    private var main: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                field(lead(0), value: DateText.range(store.config.bookingOpens, store.config.bookingCloses),
                      time: DateText.time(store.config.bookingOpens), lit: false)
                    .accessibilityLabel(line(0))
                Self.rule.frame(width: 1).padding(.vertical, 12)
                field(lead(1), value: DateText.day(store.config.eventStarts),
                      time: DateText.time(store.config.eventStarts), lit: true)
                    .accessibilityLabel(line(1))
            }
            Self.rule.frame(height: 1)
            if let home = store.homeStore {
                location(home)
            }
        }
    }

    private func field(_ label: String, value: String, time: String, lit: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(text: label, lit: lit)
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(CometType.odibee(26))
                    .tracking(0.4)
                    .foregroundStyle(lit ? CometGreen.accent : .white)
                    .shadow(color: lit ? CometGreen.accent.opacity(0.45) : .clear, radius: 8)
                Text(time).font(CometType.small).foregroundStyle(CometGreen.body)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .accessibilityElement(children: .ignore)
    }

    private func location(_ s: CometStore) -> some View {
        HStack(spacing: 10) {
            LocationPin().frame(width: 26, height: 26).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(s.area), \(s.city)".uppercased())
                    .font(CometType.odibee(20))
                    .tracking(0.5)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(CometUI.cometStore).font(CometType.small).foregroundStyle(CometGreen.body)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(CometUI.whereLine(s))
    }

    // MARK: Perforation + stub

    private var perforation: some View {
        VLine()
            .stroke(CometGreen.accent.opacity(0.35), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
            .frame(width: 1)
            .padding(.vertical, 14)
            .accessibilityHidden(true)
    }

    private var stub: some View {
        VStack(spacing: 6) {
            Text(CometUI.preBooking.uppercased())
                .font(CometType.separator).tracking(0.8)
                .foregroundStyle(CometGreen.tertiary)
                .lineLimit(1).minimumScaleFactor(0.7)
            TexturedText(text: CometUI.rupees(store.config.reserveAmount), font: CometType.odibee(30), texture: "comet_tex_benefits", tracking: 0.4)
            Barcode().frame(width: 52, height: 22).padding(.top, 4).accessibilityHidden(true)
        }
        .padding(.horizontal, 8)
        .frame(maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(CometUI.reserve(store.config.reserveAmount))
    }

    private func lead(_ i: Int) -> String {
        CometCopy.dateRows[i].lead.trimmingCharacters(in: CharacterSet(charactersIn: " -"))
    }

    private func line(_ i: Int) -> String { CometCopy.dateRows[i].lead + CometCopy.dateRows[i].rest }

    private struct VLine: Shape {
        func path(in r: CGRect) -> Path { Path { $0.move(to: CGPoint(x: r.midX, y: r.minY)); $0.addLine(to: CGPoint(x: r.midX, y: r.maxY)) } }
    }
}

// MARK: - Pieces

/// Dates in India time: "27–30 NOV", "1 DEC", "8 PM".
private enum DateText {
    private static func formatter(_ pattern: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_IN")
        f.timeZone = CometDropConfig.timeZone
        f.dateFormat = pattern
        return f
    }
    private static let dayMonth = formatter("d MMM"), dayOnly = formatter("d"), month = formatter("MMM"), hour = formatter("h a")

    static func day(_ d: Date) -> String { dayMonth.string(from: d).uppercased() }
    static func time(_ d: Date) -> String { hour.string(from: d).uppercased() }
    static func range(_ a: Date, _ b: Date) -> String {
        month.string(from: a) == month.string(from: b)
            ? "\(dayOnly.string(from: a))–\(dayMonth.string(from: b))".uppercased()
            : "\(day(a))–\(day(b))"
    }
}

/// A small-caps field label with a status dot: open for booking, lit for collection night.
private struct FieldLabel: View {
    let text: String
    var lit = false

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(lit ? CometGreen.accent : .clear)
                .overlay(Circle().strokeBorder(CometGreen.accent, lineWidth: lit ? 0 : 1.4))
                .frame(width: 6, height: 6)
                .shadow(color: lit ? CometGreen.accent : .clear, radius: 4)
            Text(text.uppercased())
                .font(CometType.small).tracking(0.8)
                .foregroundStyle(CometGreen.tertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }
}

/// A map pin with a soft pulse behind it. Reduce Motion keeps the pulse still.
private struct LocationPin: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle().fill(CometGreen.accent.opacity(0.18))
                .scaleEffect(pulse ? 1.15 : 0.8)
                .opacity(pulse ? 0 : 1)
            Circle().fill(CometGreen.accent.opacity(0.14)).frame(width: 22, height: 22)
            Image(systemName: "mappin")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(CometGreen.accent)
                .shadow(color: CometGreen.accent, radius: 4)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) { pulse = true }
        }
    }
}

/// A rounded ticket with half-round bites top and bottom where the stub tears off (`cut` points from the right).
private struct CometTicketShape: Shape {
    var cut: CGFloat
    var radius: CGFloat = 14
    var bite: CGFloat = 9

    func path(in rect: CGRect) -> Path {
        let x = rect.maxX - cut
        let body = Path(roundedRect: rect, cornerRadius: radius)
        var bites = Path()
        bites.addEllipse(in: CGRect(x: x - bite, y: rect.minY - bite, width: bite * 2, height: bite * 2))
        bites.addEllipse(in: CGRect(x: x - bite, y: rect.maxY - bite, width: bite * 2, height: bite * 2))
        return body.subtracting(bites)
    }
}

/// Decorative ticket barcode (vertical bars).
private struct Barcode: View {
    var body: some View {
        Canvas { ctx, size in
            var rng = SplitMix(seed: 29)
            var x: CGFloat = 0
            while x < size.width {
                let w = CGFloat(rng.next(1, 3))
                ctx.fill(Path(CGRect(x: x, y: 0, width: w, height: size.height)), with: .color(CometGreen.body.opacity(0.5)))
                x += w + CGFloat(rng.next(1.2, 3))
            }
        }
    }
}
