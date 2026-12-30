import SwiftUI

public struct EntertainmentCenterView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore
    @ObservedObject public var ambientEngine: AmbientAudioEngine
    public let onDiscussInChat: (String) -> Void

    public init(
        store: PersistenceStore,
        ambientEngine: AmbientAudioEngine,
        onDiscussInChat: @escaping (String) -> Void
    ) {
        self.store = store
        self.ambientEngine = ambientEngine
        self.onDiscussInChat = onDiscussInChat
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("Everything below runs 100% offline — plus optional keyless public API exploration.")
                    .font(.caption)
                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                    .frame(maxWidth: .infinity, alignment: .leading)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    hubCard("Random Questions", subtitle: "6 curious decks", icon: "questionmark.bubble.fill", tint: HBTheme.violet) {
                        RandomQuestionsView(store: store, onDiscussInChat: onDiscussInChat)
                    }
                    hubCard("Would You Rather", subtitle: "Endless & absurd", icon: "arrow.left.arrow.right.circle.fill", tint: HBTheme.purple) {
                        WouldYouRatherView(store: store, onDiscussInChat: onDiscussInChat)
                    }
                    hubCard("Interactive Stories", subtitle: "5 branching tales", icon: "book.pages.fill", tint: HBTheme.cyan) {
                        InteractiveStoryView(store: store)
                    }
                    hubCard("Weird Facts", subtitle: "8 mind-bending topics", icon: "sparkles", tint: HBTheme.emerald) {
                        WeirdFactsView(store: store, onDiscussInChat: onDiscussInChat)
                    }
                    hubCard("Mini Games", subtitle: "8 playable games", icon: "gamecontroller.fill", tint: HBTheme.amber) {
                        MiniGamesHubView(store: store, onDiscussInChat: onDiscussInChat)
                    }
                    hubCard("Random Thoughts", subtitle: "Cosmic sparks", icon: "lightbulb.max.fill", tint: HBTheme.emerald) {
                        RandomThoughtView(store: store, onDiscussInChat: onDiscussInChat)
                    }
                    hubCard("Chat Starters", subtitle: "Instant topics", icon: "bubble.left.and.text.bubble.right.fill", tint: HBTheme.cyan) {
                        ConversationStartersView(store: store, onSelectStarter: onDiscussInChat)
                    }
                    hubCard("Ambient Space", subtitle: "Rain, ocean & wind", icon: "cloud.rain.fill", tint: HBTheme.violet) {
                        AmbientExperienceView(audioEngine: ambientEngine, store: store)
                    }
                }

                // Public API Discovery Banner
                NavigationLink(destination: ExploreIntegrationsView(store: store, onDiscussInChat: onDiscussInChat)) {
                    GlassCard(padding: 16, cornerRadius: 20, glowColor: HBTheme.cyan) {
                        HStack(spacing: 14) {
                            Image(systemName: "globe.americas.fill")
                                .font(.title2)
                                .foregroundStyle(HBTheme.cyan)
                                .frame(width: 46, height: 46)
                                .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.cyan.opacity(0.16)))

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Explore Live Public APIs")
                                    .font(HBTypography.cardTitle)
                                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                Text("Open-Meteo weather, Wikipedia, Open Library books & iTunes music")
                                    .font(.caption)
                                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(HBTheme.cyan)
                        }
                    }
                }
                .buttonStyle(.plain)

                // Saved Favorites Preview
                if !store.favorites.isEmpty {
                    GlassCard(padding: 16, cornerRadius: 20) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Label("Saved Favorites (\(store.favorites.count))", systemImage: "heart.fill")
                                    .font(HBTypography.cardTitle)
                                    .foregroundStyle(HBTheme.coral)
                                Spacer()
                            }
                            ForEach(store.favorites.prefix(4)) { fav in
                                HStack(alignment: .top, spacing: 8) {
                                    Text("•").foregroundStyle(HBTheme.coral)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(fav.title)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                            .lineLimit(2)
                                        Text(fav.subtitle)
                                            .font(.caption2)
                                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    Button {
                                        store.toggleFavorite(fav)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette))
        .navigationTitle("Entertainment")
    }

    private func hubCard<Destination: View>(
        _ title: String,
        subtitle: String,
        icon: String,
        tint: Color,
        @ViewBuilder destination: () -> Destination
    ) -> some View {
        NavigationLink(destination: destination()) {
            GlassCard(padding: 15, cornerRadius: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: icon)
                        .font(.system(size: 24))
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
