import SwiftUI

public struct WeirdFactsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore
    public let onDiscussInChat: (String) -> Void

    @State private var selectedCategory: FactCategory? = nil
    @State private var currentIndex: Int = 0
    @State private var showFavoritesOnly: Bool = false

    public init(store: PersistenceStore, onDiscussInChat: @escaping (String) -> Void) {
        self.store = store
        self.onDiscussInChat = onDiscussInChat
    }

    private var displayedFacts: [WeirdFact] {
        let base = WeirdFactsCatalog.facts(in: selectedCategory)
        if showFavoritesOnly {
            return base.filter { store.isFavorite(id: $0.id) }
        }
        return base
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        categoryChip(title: "All", isSelected: selectedCategory == nil && !showFavoritesOnly) {
                            selectedCategory = nil
                            showFavoritesOnly = false
                            currentIndex = 0
                        }
                        categoryChip(title: "Saved", isSelected: showFavoritesOnly) {
                            showFavoritesOnly.toggle()
                            currentIndex = 0
                        }
                        ForEach(FactCategory.allCases) { category in
                            categoryChip(title: category.rawValue, isSelected: selectedCategory == category && !showFavoritesOnly) {
                                showFavoritesOnly = false
                                selectedCategory = category
                                currentIndex = 0
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                if displayedFacts.isEmpty {
                    HBEmptyStateView(
                        icon: "heart.slash",
                        title: "No Saved Facts Yet",
                        message: "Tap the heart on any weird fact to save it to your offline collection.",
                        actionTitle: "Browse All Facts"
                    ) {
                        showFavoritesOnly = false
                        selectedCategory = nil
                    }
                } else {
                    let safeIndex = currentIndex % displayedFacts.count
                    let fact = displayedFacts[safeIndex]

                    GlassCard(padding: 20, cornerRadius: 24, glowColor: HBTheme.cyan) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Label(fact.category.rawValue, systemImage: fact.category.sfSymbol)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(HBTheme.cyan)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(HBTheme.cyan.opacity(0.16)))

                                Spacer()

                                Text("\(safeIndex + 1) / \(displayedFacts.count)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))

                                Button {
                                    store.toggleFavorite(FavoriteItem(
                                        id: fact.id,
                                        kind: .fact,
                                        title: fact.headline,
                                        subtitle: fact.detail
                                    ))
                                    HapticsManager.shared.selection()
                                } label: {
                                    Image(systemName: store.isFavorite(id: fact.id) ? "heart.fill" : "heart")
                                        .font(.title3)
                                        .foregroundStyle(HBTheme.coral)
                                }
                            }

                            Text(fact.headline)
                                .font(HBTypography.sectionTitle)
                                .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                            Text(fact.detail)
                                .font(.body)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))

                            Text(fact.discussionHook)
                                .font(.footnote.italic())
                                .foregroundStyle(HBTheme.emerald)

                            HStack(spacing: 10) {
                                Button {
                                    currentIndex = (safeIndex + 1) % displayedFacts.count
                                    HapticsManager.shared.tap(intensity: 0.4)
                                } label: {
                                    Label("Next Fact", systemImage: "arrow.right.circle.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.violet))
                                }

                                Button {
                                    onDiscussInChat("Whoa, check out this fact: \(fact.headline) \(fact.detail) Let's talk about it!")
                                } label: {
                                    Label("Talk About It", systemImage: "bubble.left.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.cyan))
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding(.horizontal)

                    // Quick Shuffle Button
                    Button {
                        currentIndex = Int.random(in: 0..<displayedFacts.count)
                        HapticsManager.shared.selection()
                    } label: {
                        Label("Shuffle Random Fact", systemImage: "shuffle")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(HBTheme.cyan)
                    }
                }
            }
            .padding(.vertical)
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette))
        .navigationTitle("Weird Facts")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            store.recordActivity(title: "Explored Weird Facts", category: "Entertainment", sfSymbol: "sparkles")
        }
    }

    private func categoryChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isSelected ? .white : HBTheme.primaryText(for: colorScheme))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(isSelected ? HBTheme.cyan : HBTheme.surface(for: colorScheme))
                )
        }
        .buttonStyle(.plain)
    }
}
