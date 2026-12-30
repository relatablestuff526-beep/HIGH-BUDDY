import SwiftUI

public struct CreativeChallengeView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore
    public let onShareWithBuddy: (String) -> Void

    @State private var promptIndex: Int = 0
    @State private var creationText: String = ""
    @State private var savedBanner: Bool = false

    private let prompts = GameLogicEngines.creativeChallenges

    public init(store: PersistenceStore, onShareWithBuddy: @escaping (String) -> Void) {
        self.store = store
        self.onShareWithBuddy = onShareWithBuddy
    }

    public var body: some View {
        ScrollView {
            let prompt = prompts[promptIndex % prompts.count]
            VStack(spacing: 16) {
                GlassCard(padding: 18, cornerRadius: 22, glowColor: HBTheme.purple) {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Creative Spark", systemImage: "paintbrush.pointed.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(HBTheme.purple)
                        Text(prompt)
                            .font(HBTypography.sectionTitle)
                    }
                }

                TextEditor(text: $creationText)
                    .frame(minHeight: 140)
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(HBTheme.surface(for: colorScheme))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(HBTheme.cardStroke(for: colorScheme), lineWidth: 1)
                    )

                if savedBanner {
                    Text("Saved to your offline Favorites!")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(HBTheme.emerald)
                }

                HStack(spacing: 10) {
                    Button {
                        let cleaned = creationText.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleaned.isEmpty else { return }
                        store.toggleFavorite(FavoriteItem(
                            id: "creative-\(UUID().uuidString.prefix(8))",
                            kind: .thought,
                            title: prompt,
                            subtitle: cleaned
                        ))
                        savedBanner = true
                        HapticsManager.shared.success()
                    } label: {
                        Label("Save Creation", systemImage: "bookmark.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.emerald))
                    }
                    .disabled(creationText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Button {
                        let cleaned = creationText.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !cleaned.isEmpty else { return }
                        onShareWithBuddy("I did this creative challenge: \"\(prompt)\" — Here's what I came up with: \(cleaned)")
                    } label: {
                        Label("Show Buddy", systemImage: "paperplane.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.violet))
                    }
                    .disabled(creationText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Button("New Creative Prompt") {
                    promptIndex = (promptIndex + 1) % prompts.count
                    creationText = ""
                    savedBanner = false
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(HBTheme.cyan)
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: .twilightPrism))
        .navigationTitle("Creative Challenges")
        .navigationBarTitleDisplayMode(.inline)
    }
}
