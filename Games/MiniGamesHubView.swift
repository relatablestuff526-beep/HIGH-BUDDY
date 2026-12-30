import SwiftUI

public struct MiniGamesHubView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore
    public let onDiscussInChat: (String) -> Void

    public init(store: PersistenceStore, onDiscussInChat: @escaping (String) -> Void) {
        self.store = store
        self.onDiscussInChat = onDiscussInChat
    }

    public var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                gameTile(title: "Word Association", subtitle: "Fast word chain", icon: "link.circle.fill", tint: HBTheme.violet) {
                    WordAssociationGameView()
                }
                gameTile(title: "Memory Pulse", subtitle: "Repeat the glow", icon: "square.grid.2x2.fill", tint: HBTheme.cyan) {
                    MemorySequenceGameView()
                }
                gameTile(title: "Number Guess", subtitle: "Higher or lower", icon: "number.circle.fill", tint: HBTheme.purple) {
                    NumberGuessGameView()
                }
                gameTile(title: "Trivia", subtitle: "Offline brain quiz", icon: "lightbulb.fill", tint: HBTheme.amber) {
                    TriviaGameView()
                }
                gameTile(title: "Riddles", subtitle: "Clever brain teasers", icon: "questionmark.diamond.fill", tint: HBTheme.emerald) {
                    RiddlesGameView()
                }
                gameTile(title: "Pattern Finder", subtitle: "Spot the sequence", icon: "aqi.medium", tint: HBTheme.cyan) {
                    PatternRecognitionGameView()
                }
                gameTile(title: "Quick Reaction", subtitle: "Millisecond reflex", icon: "bolt.circle.fill", tint: HBTheme.emerald) {
                    QuickReactionGameView()
                }
                gameTile(title: "Creative Spark", subtitle: "Mini imagination prompts", icon: "paintbrush.pointed.fill", tint: HBTheme.purple) {
                    CreativeChallengeView(store: store, onShareWithBuddy: onDiscussInChat)
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette))
        .navigationTitle("Mini Games")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func gameTile<Destination: View>(
        title: String,
        subtitle: String,
        icon: String,
        tint: Color,
        @ViewBuilder destination: () -> Destination
    ) -> some View {
        NavigationLink(destination: destination()) {
            GlassCard(padding: 15, cornerRadius: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: icon)
                        .font(.system(size: 26))
                        .foregroundStyle(tint)
                        .frame(width: 44, height: 44)
                        .background(RoundedRectangle(cornerRadius: 12).fill(tint.opacity(0.16)))

                    Text(title)
                        .font(HBTypography.cardTitle)
                        .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                        .lineLimit(1)

                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
    }
}
