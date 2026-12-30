import SwiftUI

public struct RandomQuestionsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore
    public let onDiscussInChat: (String) -> Void

    @State private var selectedCategory: QuestionCategory? = nil
    @State private var currentIndex: Int = 0

    public init(store: PersistenceStore, onDiscussInChat: @escaping (String) -> Void) {
        self.store = store
        self.onDiscussInChat = onDiscussInChat
    }

    private var pool: [RandomQuestion] {
        guard let selectedCategory else { return EntertainmentContentEngine.randomQuestions }
        return EntertainmentContentEngine.randomQuestions.filter { $0.category == selectedCategory }
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        pill("All", active: selectedCategory == nil) {
                            selectedCategory = nil
                            currentIndex = 0
                        }
                        ForEach(QuestionCategory.allCases) { cat in
                            pill(cat.rawValue, active: selectedCategory == cat) {
                                selectedCategory = cat
                                currentIndex = 0
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                if !pool.isEmpty {
                    let q = pool[currentIndex % pool.count]
                    GlassCard(padding: 20, cornerRadius: 24, glowColor: HBTheme.violet) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Label(q.category.rawValue, systemImage: q.category.sfSymbol)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(HBTheme.violet)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(HBTheme.violet.opacity(0.16)))
                                Spacer()
                                Button {
                                    store.toggleFavorite(FavoriteItem(id: q.id, kind: .question, title: q.prompt, subtitle: q.category.rawValue))
                                    HapticsManager.shared.selection()
                                } label: {
                                    Image(systemName: store.isFavorite(id: q.id) ? "heart.fill" : "heart")
                                        .font(.title3)
                                        .foregroundStyle(HBTheme.coral)
                                }
                            }

                            Text(q.prompt)
                                .font(HBTypography.sectionTitle)
                                .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                            Text(q.followUp)
                                .font(.subheadline)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))

                            HStack(spacing: 10) {
                                Button {
                                    currentIndex = (currentIndex + 1) % pool.count
                                    HapticsManager.shared.tap(intensity: 0.45)
                                } label: {
                                    Label("Next Question", systemImage: "sparkles")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.violet))
                                }

                                Button {
                                    onDiscussInChat("Let's answer this together: \(q.prompt)")
                                } label: {
                                    Label("Chat About It", systemImage: "bubble.left.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.cyan))
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette))
        .navigationTitle("Random Questions")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func pill(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? .white : HBTheme.primaryText(for: colorScheme))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(active ? HBTheme.violet : HBTheme.surface(for: colorScheme)))
        }
        .buttonStyle(.plain)
    }
}
