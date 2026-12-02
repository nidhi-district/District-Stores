import SwiftUI

private typealias M = BackstageTokens.Mapped

/// "Explore the COLLECTION" (Figma "Updated 30 OCT"): the six boxes in a coverflow, the centre one full size, its
/// neighbours smaller either side, a green glow behind. The centred box's name and line sit underneath with the way
/// through to choosing it. Display only: the user picks their pair on the product page.
struct CometCollectionSection: View {
    @Environment(CometDropStore.self) private var store
    @State private var centred: String?

    private var editions: [CometEdition] { store.config.editions }
    private var current: CometEdition { store.config.edition(centred ?? "") ?? editions[0] }

    var body: some View {
        VStack(spacing: 4) {
            VStack(spacing: 6) {
                TexturedText(text: CometUI.exploreThe, font: CometType.odibee(24), texture: "comet_tex_explore", tracking: 0.48)
                Image("comet_collection_logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 207)
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(CometCopy.collectionTitle)
            .accessibilityAddTraits(.isHeader)

            ScrollView(.horizontal) {
                LazyHStack(spacing: -24) {
                    ForEach(editions) { e in
                        BoxCutout(edition: e.id, width: 236)
                            .frame(width: 245, height: 381)
                            .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                                content
                                    .scaleEffect(phase.isIdentity ? 1 : 0.72)
                                    .opacity(phase.isIdentity ? 1 : 0.55)
                            }
                            .onTapGesture { withAnimation(.snappy) { centred = e.id } }
                            .id(e.id)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("\(e.name). \(e.line)")
                            .accessibilityAddTraits(.isButton)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollIndicators(.hidden)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $centred, anchor: .center)
            .safeAreaPadding(.horizontal, 78)
            .frame(height: 400)
            .background {
                RadialGradient(colors: [CometGreen.deep.opacity(0.55), CometGreen.floor.opacity(0.4), .clear],
                               center: .center, startRadius: 0, endRadius: 230)
                    .frame(width: 520, height: 520)
                    .allowsHitTesting(false)
            }
            .sensoryFeedback(.selection, trigger: centred)
            .onChange(of: centred) { _, id in
                if let id { store.reveal(id) }
            }

            VStack(spacing: 8) {
                Text(current.name)
                    .font(CometType.title2)
                    .foregroundStyle(.white)
                Text(current.line)
                    .font(CometType.body3)
                    .lineSpacing(4)
                    .foregroundStyle(CometGreen.tertiary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3, reservesSpace: true)
                    .padding(.horizontal, 40)
                Button {
                    store.choose(current.id, source: "collection")
                    store.path.append(.product)
                } label: {
                    Text(CometUI.choosePair)
                        .font(CometType.title4)
                        .foregroundStyle(CometGreen.accent)
                        .padding(.horizontal, 22)
                        .frame(height: 40)
                        .overlay(Capsule().strokeBorder(CometGreen.accent.opacity(0.5), lineWidth: 1))
                }
                .buttonStyle(ComicPressStyle())
                .padding(.top, 6)
            }
            .id(current.id)
            .transition(.opacity)
            .animation(.easeOut(duration: 0.25), value: current.id)
        }
    }
}
