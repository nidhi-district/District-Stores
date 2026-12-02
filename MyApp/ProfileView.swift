import SwiftUI
import UIKit

private typealias M = BackstageTokens.Mapped
private typealias R = BackstageTokens.Responsive

/// Opens the profile from the Stores header.
struct ProfilePresentation: Identifiable {
    let id = "profile"
    /// Lands on the full profile instead of the menu.
    var startsExpanded = false
}

/// The District profile (Figma "Social - Trust Markers"). It opens as the side menu; pulling its header down, or tapping
/// "Pull to view profile", opens the full profile in place, and Back returns to the menu.
struct ProfileView: View {
    /// How far the header has to be pulled before letting go opens the profile.
    static let releaseDistance: CGFloat = 84
    private static let page = "profilePage"

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded: Bool
    @State private var pull: CGFloat = 0

    init(startsExpanded: Bool = false) {
        _expanded = State(initialValue: startsExpanded)
    }

    #if DEBUG
    private static var launchAnchor: UnitPoint {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-profileAnchor"), i + 1 < args.count, let y = Double(args[i + 1]) { return UnitPoint(x: 0.5, y: y) }
        return .top
    }
    #endif

    private var motion: Animation {
        reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.52, dampingFraction: 0.86)
    }

    var body: some View {
        GeometryReader { geo in
            ScrollViewReader { proxy in
                ScrollView(.vertical) {
                    VStack(spacing: R.spacingSpace0) {
                        ProfileHero(width: geo.size.width, safeTop: geo.safeAreaInsets.top, expanded: expanded, pull: pull,
                                    onBack: back, onViewProfile: openProfile)
                            .id("top")
                            .onGeometryChange(for: CGFloat.self) { max(0, $0.frame(in: .named(Self.page)).minY) } action: { pull = $0 }
                            .background(PullReleaseObserver(distance: Self.releaseDistance, onRelease: openProfile))
                            .zIndex(1)

                        if expanded {
                            ProfileFullContent()
                                .padding(.top, R.spacingSpace24)
                                .transition(.opacity.combined(with: .offset(y: 36)))
                        } else {
                            ProfileMenuContent()
                                .padding(.top, R.spacingSpace32)
                                .transition(.opacity.combined(with: .offset(y: 36)))
                        }
                    }
                    .padding(.bottom, R.spacingSpace40)
                }
                .scrollIndicators(.hidden)
                #if DEBUG
                // `-profileAnchor <0…1>` opens the page part of the way down.
                .defaultScrollAnchor(Self.launchAnchor)
                #endif
                // Named inside the safe-area override, so the page's resting top reads 0 and `pull` is the true overscroll.
                .coordinateSpace(name: Self.page)
                .ignoresSafeArea(edges: .top)
                .onChange(of: expanded) {
                    if !expanded { withAnimation(motion) { proxy.scrollTo("top", anchor: .top) } }
                }
            }
        }
        .background(M.backgroundPrimary.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .sensoryFeedback(.impact(weight: .medium), trigger: pull >= Self.releaseDistance) { _, reached in reached && !expanded }
    }

    private func openProfile() {
        guard !expanded else { return }
        withAnimation(motion) { expanded = true }
    }

    private func back() {
        if expanded {
            withAnimation(motion) { expanded = false }
        } else {
            dismiss()
        }
    }
}

// MARK: - Hero

/// The photo-tinted header. Positions are the Figma frame's (375 wide, 62pt status bar), centred on wider phones and moved
/// with the real status bar. The menu and the profile share it, so the portrait and stickers settle from one into the other.
private struct ProfileHero: View {
    let width: CGFloat
    let safeTop: CGFloat
    let expanded: Bool
    let pull: CGFloat
    let onBack: () -> Void
    let onViewProfile: () -> Void

    private var drop: CGFloat { safeTop - 62 }
    private var height: CGFloat { (expanded ? 438 : 415) + drop }
    private var releasing: Bool { !expanded && pull >= ProfileView.releaseDistance }
    private func x(_ value: CGFloat) -> CGFloat { width / 2 + value - 187.5 }
    private func y(_ value: CGFloat) -> CGFloat { value + drop }

    var body: some View {
        ZStack(alignment: .topLeading) {
            portrait.offset(x: x(124), y: y(111.5))
            stickers
            ProfileTagBubble(text: ProfileData.tag).offset(x: x(188), y: y(115.5))
            identity.frame(width: width).offset(y: y(308.5))

            if expanded {
                HStack(spacing: R.spacingSpace0) {
                    ForEach(ProfileData.stats) { ProfileStat(stat: $0) }
                }
                .frame(width: 284)
                .offset(x: x(45.5), y: y(384.5))
                .transition(.opacity.combined(with: .offset(y: 14)))
            } else {
                pullHint
                    .frame(width: width)
                    .offset(y: height - 44)
                    .transition(.opacity)
            }

            topBar.frame(width: width).offset(y: y(68))
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .background(alignment: .top) { backdrop }
    }

    private var backdrop: some View {
        let radius: CGFloat = expanded ? 0 : R.cornerRadiusCorner32
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: radius, bottomTrailingRadius: radius, style: .continuous)
        let side = max(512, width * 1.366)
        return ZStack(alignment: .top) {
            M.backgroundPrimary
            Image(decorative: ProfileData.photo)
                .resizable()
                .scaledToFill()
                .frame(width: side, height: side)
                .blur(radius: 60)
                .opacity(expanded ? 1 : 0.7)
                .offset(y: y(-139) + pull)
            // The photo's bright background would otherwise wash out the status bar and the buttons.
            LinearGradient(colors: [.black.opacity(0.42), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 190 + pull)
            // On the full profile the header has no edge: it melts into the page.
            LinearGradient(colors: [M.backgroundPrimary.opacity(0), M.backgroundPrimary], startPoint: .top, endPoint: .bottom)
                .frame(height: 150)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .opacity(expanded ? 1 : 0)
        }
        .frame(width: width, height: height + pull)
        .clipShape(shape)
        .overlay { shape.strokeBorder(M.borderSubtle, lineWidth: R.stroke1Px).opacity(expanded ? 0 : 1) }
        .offset(y: -pull)
    }

    private var topBar: some View {
        HStack(spacing: R.spacingSpace4) {
            GlassIconButton(systemName: "arrow.left", label: expanded ? "Back to menu" : "Close profile", size: 36, action: onBack)
            Spacer(minLength: 0)
            ProfileHeroButton(icon: "pf_ic_pencil", iconSize: 16, label: "Edit profile")
            ProfileHeroButton(icon: "pf_ic_more", iconSize: 20, label: "More options")
        }
        .padding(.horizontal, R.spacingSpace12)
    }

    private var portrait: some View {
        ZStack(alignment: .topLeading) {
            Image(ProfileData.photo)
                .resizable()
                .scaledToFill()
                .frame(width: 171, height: 171)
                .frame(width: 119, height: 169)
                .clipShape(Capsule())
                .accessibilityLabel("Profile photo of \(ProfileData.name)")
                .offset(x: 4, y: 6)
            Capsule()
                .strokeBorder(.white.opacity(0.42), lineWidth: R.stroke2Px)
                .frame(width: 125, height: 176)
                .offset(x: 1, y: 2.5)
            Button {} label: {
                Image(decorative: "pf_ic_edit")
                    .frame(width: 16, height: 16)
                    .padding(R.spacingSpace8)
                    .background(M.surfaceSecondary, in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Change profile photo")
            .offset(x: 84 - 6, y: 154.5 - 6)
        }
        .frame(width: 127, height: 181, alignment: .topLeading)
    }

    /// The same stickers, in the same places, on the menu and the full profile.
    private var stickers: some View {
        ZStack {
            sticker("pf_sticker_clapper", centre: CGPoint(x: 265.88, y: 207.61), size: CGSize(width: 67.45, height: 71.8), rotation: -10.42)
            sticker("pf_sticker_pizza", centre: CGPoint(x: 109.2, y: 236.2), size: CGSize(width: 81.82, height: 81.82),
                    rotation: 148.69, flipped: true)
            sticker("pf_sticker_mic", centre: CGPoint(x: 114.96, y: 165.96), size: CGSize(width: 73.88, height: 73.88), rotation: 14.39)
        }
        .frame(width: width, height: height)
        .allowsHitTesting(false)
    }

    private func sticker(_ name: String, centre: CGPoint, size: CGSize, rotation: Double, flipped: Bool = false) -> some View {
        Image(decorative: name)
            .resizable()
            .frame(width: size.width, height: size.height)
            .scaleEffect(y: flipped ? -1 : 1)
            .rotationEffect(.degrees(rotation))
            .shadow(color: .black.opacity(0.15), radius: 2, y: 4)
            .position(x: x(centre.x), y: y(centre.y))
    }

    private var identity: some View {
        VStack(spacing: 2) {
            Text(ProfileData.name)
                .backstageText(.hubTitle1)
                .foregroundStyle(M.textPrimary)
            (Text(ProfileData.followers).foregroundStyle(M.textPrimary)
             + Text(" Followers • ").foregroundStyle(M.textSecondary)
             + Text(ProfileData.following).foregroundStyle(M.textPrimary)
             + Text(" Following").foregroundStyle(M.textSecondary))
                .backstageText(.label3)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }

    private var pullHint: some View {
        Button(action: onViewProfile) {
            HStack(spacing: 5) {
                Text(releasing ? "Release to view profile" : "Pull to view profile")
                    .backstageText(.label2)
                    .foregroundStyle(M.textPrimary)
                    .contentTransition(.opacity)
                ProfileCaret(flipped: releasing)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("View profile")
        .animation(.easeInOut(duration: 0.18), value: releasing)
    }
}

/// A 36pt round glass button on the hero, with a 44pt target.
private struct ProfileHeroButton: View {
    let icon: String
    let iconSize: CGFloat
    let label: String

    var body: some View {
        Button {} label: {
            Image(decorative: icon)
                .frame(width: iconSize, height: iconSize)
                .frame(width: 36, height: 36)
                .liquidGlass(in: Circle(), interactive: true, clear: true)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// "Wine & Dine Only", drifting in a slow circle over the portrait as in the Figma prototype.
private struct ProfileTagBubble: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let angle = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate * 2 * .pi / (16.0 / 3)
            bubble.offset(x: 3 * sin(angle), y: 3 * (1 - cos(angle)))
        }
    }

    private var bubble: some View {
        Text(text)
            .font(.custom("Figtree-SemiBold", fixedSize: 13))
            .tracking(0.39)
            .foregroundStyle(.white)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, R.spacingSpace8)
            .frame(height: 24)
            .background(M.surfaceSecondary, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(M.borderSubtle, lineWidth: R.stroke1Px))
            .overlay(alignment: .bottomLeading) {
                ProfileBubbleTail()
                    .fill(M.surfaceSecondary)
                    .frame(width: 9, height: 4.6)
                    .offset(x: 17, y: 4.2)
            }
            .overlay(alignment: .bottomLeading) {
                Circle()
                    .fill(M.surfaceSecondary)
                    .frame(width: 4, height: 3)
                    .offset(x: 14, y: 8)
            }
            .shadow(color: .black.opacity(0.12), radius: 3, y: 4)
    }
}

private struct ProfileBubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.25, y: rect.maxY))
            p.closeSubpath()
        }
    }
}

/// The double caret beside "Pull to view profile": bobs and fades on a one-second beat.
private struct ProfileCaret: View {
    let flipped: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let beat = reduceMotion ? 1 : (1 - cos(context.date.timeIntervalSinceReferenceDate * 2 * .pi)) / 2
            Image(decorative: "pf_ic_caret_double")
                .frame(width: 12, height: 12)
                .rotationEffect(.degrees(flipped ? 180 : 0))
                .offset(y: reduceMotion ? 0 : -3 + 6 * beat)
                .opacity(0.4 + 0.6 * beat)
        }
        .frame(width: 12, height: 12)
    }
}

/// One headline number: Anton fading out at its foot, over a small label pill.
private struct ProfileStat: View {
    let stat: ProfileData.Stat

    var body: some View {
        VStack(spacing: 1) {
            Text(stat.value)
                .font(.custom("Anton-Regular", fixedSize: 36))
                .tracking(0.72)
                .foregroundStyle(M.textPrimary)
                .fixedSize()
                .offset(y: -4)
                .frame(height: 27)
                // Solid through the top of the digits, gone by the time they reach the pill.
                .mask {
                    LinearGradient(stops: [.init(color: .black, location: 0.42), .init(color: .clear, location: 0.86)],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(width: 120, height: 42)
                }
            Text(stat.label)
                .backstageText(.label2)
                .foregroundStyle(M.textPrimary)
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(M.surfaceTransparent, in: RoundedRectangle(cornerRadius: R.cornerRadiusCorner8, style: .continuous))
                .shadow(color: .black.opacity(0.43), radius: 19, y: -6)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stat.value) \(stat.label.lowercased())")
    }
}

// MARK: - Pull release

/// Reports the moment the finger lifts with the page pulled past `distance`. SwiftUI has no scroll-phase API on iOS 17, so
/// this listens to the enclosing scroll view's own pan gesture.
private struct PullReleaseObserver: UIViewRepresentable {
    let distance: CGFloat
    let onRelease: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        context.coordinator.distance = distance
        context.coordinator.onRelease = onRelease
        DispatchQueue.main.async { context.coordinator.attach(near: view) }
    }

    static func dismantleUIView(_ view: UIView, coordinator: Coordinator) {
        coordinator.detach()
    }

    final class Coordinator: NSObject {
        var distance: CGFloat = 0
        var onRelease: () -> Void = {}
        private weak var scrollView: UIScrollView?

        func attach(near view: UIView) {
            guard scrollView == nil else { return }
            var candidate = view.superview
            while let current = candidate, !(current is UIScrollView) { candidate = current.superview }
            guard let found = candidate as? UIScrollView else { return }
            scrollView = found
            found.panGestureRecognizer.addTarget(self, action: #selector(panned(_:)))
        }

        func detach() {
            scrollView?.panGestureRecognizer.removeTarget(self, action: #selector(panned(_:)))
        }

        @objc private func panned(_ gesture: UIPanGestureRecognizer) {
            guard gesture.state == .ended, let scrollView else { return }
            if -(scrollView.contentOffset.y + scrollView.adjustedContentInset.top) >= distance { onRelease() }
        }
    }
}

#Preview("Menu") { ProfileView() }
#Preview("Profile") { ProfileView(startsExpanded: true) }
