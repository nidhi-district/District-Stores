import SwiftUI

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive
private typealias C = CometPalette

/// The booking: pair, size, city and store, and the entry QR once the payment is confirmed. On event night the landing
/// page puts this one tap away.
struct CometPassView: View {
    @Environment(CometDropStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: R.spacingSpace24) {
                if let booking = store.booking, let edition = store.config.edition(booking.editionID),
                   let venue = store.config.store(booking.storeID) {
                    hero(booking)
                    ticket(booking, edition: edition, venue: venue)
                    Text(CometCopy.howTo[2])
                        .backstageText(.body3)
                        .foregroundStyle(M.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    if booking.status == .paymentPending {
                        Button(CometUI.checkStatus) { Task { await store.checkPending() } }
                            .buttonStyle(BackstageSecondaryButtonStyle())
                    }
                } else if store.loadState == .loading {
                    ProgressView().tint(M.iconSecondary).padding(.top, 160)
                        .accessibilityLabel(CometUI.loading)
                } else {
                    CometNotice(tone: .warning, text: CometUI.loadFailed, actionTitle: CometUI.tryAgain) {
                        Task { await store.load() }
                    }
                    .padding(.top, 120)
                }
            }
            .padding(.horizontal, R.spacingSpace20)
            .padding(.top, 64)
            .padding(.bottom, R.spacingSpace48)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background {
            ZStack {
                C.ink
                RadialGradient(colors: [Color.white.opacity(0.08), .clear], center: .top, startRadius: 0, endRadius: 420)
            }
            .ignoresSafeArea()
        }
        .cometStatusScrim()
        .overlay(alignment: .topLeading) {
            GlassIconButton(systemName: "arrow.left", label: CometUI.back) { dismiss() }
                .padding(.horizontal, R.spacingSpace16)
                .padding(.top, R.spacingSpace4)
        }
        .onAppear {
            CometAnalytics.track(.pageView(screen: "pass", phase: store.currentPhase ?? .teaser, source: "booking"))
        }
    }

    private func hero(_ booking: CometBooking) -> some View {
        let confirmed = booking.status == .confirmed
        return VStack(spacing: R.spacingSpace8) {
            Image(store.config.logoImage)
                .resizable()
                .scaledToFit()
                .frame(height: 26)
                .padding(.bottom, R.spacingSpace8)
                .accessibilityLabel("Comet")
            Text(confirmed ? CometUI.youreIn : CometUI.paymentPending)
                .font(CometFont.display(30))
                .tracking(-0.6)
                .foregroundStyle(M.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(confirmed ? CometCopy.howTo[1] : CometUI.paymentPendingDetail)
                .backstageText(.body2)
                .foregroundStyle(M.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func ticket(_ booking: CometBooking, edition: CometEdition, venue: CometStore) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: R.spacingSpace16) {
                if booking.status == .confirmed, !booking.qrToken.isEmpty {
                    CometQRCode(token: booking.qrToken)
                        .frame(width: 208, height: 208)
                        .padding(R.spacingSpace12)
                        .background(Color.white, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous))
                        .accessibilityLabel("Entry QR code for booking \(booking.id)")
                } else {
                    VStack(spacing: R.spacingSpace8) {
                        Image(systemName: "qrcode").font(.system(size: 44, weight: .light)).foregroundStyle(M.iconTertiary)
                        Text(CometUI.qrAfterPayment)
                            .backstageText(.body3)
                            .foregroundStyle(M.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(width: 232, height: 232)
                    .background(C.surface, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner16, style: .continuous))
                    .accessibilityElement(children: .combine)
                }
                HStack(spacing: R.spacingSpace8) {
                    Text(CometUI.bookingID).backstageText(.body3).foregroundStyle(M.textSecondary)
                    Text(booking.id)
                        .font(.custom("BeVietnamPro-SemiBold", size: 14, relativeTo: .body))
                        .tracking(0.6)
                        .foregroundStyle(M.textPrimary)
                        .textSelection(.enabled)
                    if booking.status == .confirmed {
                        Text(CometUI.confirmed)
                            .backstageText(.label3)
                            .foregroundStyle(C.success)
                            .padding(.horizontal, R.spacingSpace8)
                            .padding(.vertical, 2)
                            .background(C.success.opacity(0.12), in: Capsule())
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .padding(.vertical, R.spacingSpace24)
            .frame(maxWidth: .infinity)

            perforation

            VStack(spacing: 0) {
                row(CometUI.pair, edition.name)
                if let size = booking.size { row(CometUI.size, "UK \(size)") }
                row(CometUI.store, "\(venue.city) (\(venue.area))")
                row(nil, CometCopy.dateRows[1].lead + CometCopy.dateRows[1].rest)
                row(nil, CometUI.paid(store.config.reserveAmount), last: true)
            }
            .padding(.horizontal, R.spacingSpace16)
        }
        .background(C.inkRaised, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: R.cornerRadiusCorner24, style: .continuous).strokeBorder(C.hairline, lineWidth: R.stroke1Px))
    }

    private var perforation: some View {
        Line()
            .stroke(C.hairline, style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
            .frame(height: 1)
            .padding(.horizontal, R.spacingSpace16)
            .accessibilityHidden(true)
    }

    private func row(_ label: String?, _ value: String, last: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: R.spacingSpace12) {
                if let label {
                    Text(label).backstageText(.body3).foregroundStyle(M.textSecondary)
                    Spacer(minLength: R.spacingSpace12)
                    Text(value).backstageText(.label2).foregroundStyle(M.textPrimary).multilineTextAlignment(.trailing)
                } else {
                    Text(value).backstageText(.label2).foregroundStyle(M.textPrimary)
                    Spacer(minLength: 0)
                }
            }
            .padding(.vertical, 14)
            .accessibilityElement(children: .combine)
            if !last { Rectangle().fill(C.hairline).frame(height: R.stroke1Px) }
        }
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: rect.minX, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            return p
        }
    }
}
