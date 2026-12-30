import SwiftUI

public struct RandomThoughtView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore
    public let onDiscussInChat: (String) -> Void

    @State private var currentThought: String = EntertainmentContentEngine.randomThoughts[0]

    public init(store: PersistenceStore, onDiscussInChat: @escaping (String) -> Void) {
        self.store = store
        self.onDiscussInChat = onDiscussInChat
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                GlassCard(padding: 22, cornerRadius: 24, glowColor: HBTheme.emerald) {
                    VStack(alignment: .leading, spacing: 14) {
                        Label("Cosmic Thought Spark", systemImage: "lightbulb.max.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(HBTheme.emerald)
                        Text(currentThought)
                            .font(HBTypography.sectionTitle)
                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                            .lineSpacing(4)
                    }
                }

                PrimaryActionButton("Generate New Thought", systemImage: "sparkles", palette: .emeraldPulse) {
                    let pool = EntertainmentContentEngine.randomThoughts.filter { $0 != currentThought }
                    currentThought = pool.randomElement() ?? EntertainmentContentEngine.randomThoughts[0]
                }

                Button {
                    onDiscussInChat("Random thought for you: \(currentThought) What do you make of that?")
                } label: {
                    Label("Explore This Thought With Buddy", systemImage: "bubble.left.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(HBTheme.cyan)
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette))
        .navigationTitle("Random Thoughts")
        .navigationBarTitleDisplayMode(.inline)
    }
}
