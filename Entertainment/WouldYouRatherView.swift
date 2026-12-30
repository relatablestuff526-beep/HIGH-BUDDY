import SwiftUI

public struct WouldYouRatherView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore
    public let onDiscussInChat: (String) -> Void

    @State private var selectedCategory: WouldYouRatherCategory? = nil
    @State private var absurdityLevel: Double = 3
    @State private var currentPrompt: WouldYouRatherPrompt = EntertainmentContentEngine.wouldYouRatherPool[0]
    @State private var chosenOption: String? = nil

    public init(store: PersistenceStore, onDiscussInChat: @escaping (String) -> Void) {
        self.store = store
        self.onDiscussInChat = onDiscussInChat
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                GlassCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                catPill("Any", active: selectedCategory == nil) { selectedCategory = nil }
                                ForEach(WouldYouRatherCategory.allCases) { cat in
                                    catPill(cat.rawValue, active: selectedCategory == cat) { selectedCategory = cat }
                                }
                            }
                        }

                        HStack {
                            Text("Absurdity Level")
                                .font(.caption.weight(.semibold))
                            Spacer()
                            Text("\(Int(absurdityLevel)) / 5")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(HBTheme.cyan)
                        }
                        Slider(value: $absurdityLevel, in: 1...5, step: 1)
                            .tint(HBTheme.purple)
                    }
                }

                GlassCard(padding: 18, cornerRadius: 24, glowColor: HBTheme.purple) {
                    VStack(spacing: 14) {
                        HStack {
                            Text("WOULD YOU RATHER...")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(HBTheme.cyan)
                            Spacer()
                            Button {
                                store.toggleFavorite(FavoriteItem(
                                    id: currentPrompt.id,
                                    kind: .wouldYouRather,
                                    title: currentPrompt.optionA,
                                    subtitle: "OR: \(currentPrompt.optionB)"
                                ))
                                HapticsManager.shared.selection()
                            } label: {
                                Image(systemName: store.isFavorite(id: currentPrompt.id) ? "heart.fill" : "heart")
                                    .foregroundStyle(HBTheme.coral)
                            }
                        }

                        optionCard(label: "A", text: currentPrompt.optionA, accent: HBTheme.violet, isPicked: chosenOption == "A") {
                            chosenOption = "A"
                            HapticsManager.shared.tap()
                        }

                        Text("OR")
                            .font(.caption.weight(.black))
                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))

                        optionCard(label: "B", text: currentPrompt.optionB, accent: HBTheme.emerald, isPicked: chosenOption == "B") {
                            chosenOption = "B"
                            HapticsManager.shared.tap()
                        }

                        if let chosenOption {
                            Text(chosenOption == "A" ? currentPrompt.buddyReactionA : currentPrompt.buddyReactionB)
                                .font(.subheadline)
                                .foregroundStyle(HBTheme.cyan)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.cyan.opacity(0.12)))
                        }
                    }
                }

                HStack(spacing: 10) {
                    PrimaryActionButton("Next Prompt", systemImage: "arrow.triangle.2.circlepath", palette: .auroraViolet) {
                        loadNextPrompt()
                    }
                }

                Button {
                    onDiscussInChat("Would you rather: \(currentPrompt.optionA) OR \(currentPrompt.optionB)?")
                } label: {
                    Label("Debate This With Buddy", systemImage: "bubble.left.and.bubble.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(HBTheme.cyan)
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette))
        .navigationTitle("Would You Rather")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func optionCard(label: String, text: String, accent: Color, isPicked: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(label)
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(accent))
                Text(text)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                    .multilineTextAlignment(.leading)
                Spacer()
                if isPicked {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(accent)
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isPicked ? accent.opacity(0.18) : HBTheme.elevatedSurface(for: colorScheme))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(isPicked ? accent : Color.clear, lineWidth: 1.5)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func catPill(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? .white : HBTheme.primaryText(for: colorScheme))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(active ? HBTheme.purple : HBTheme.elevatedSurface(for: colorScheme)))
        }
        .buttonStyle(.plain)
    }

    private func loadNextPrompt() {
        chosenOption = nil
        let targetAbsurdity = Int(absurdityLevel)
        let matching = EntertainmentContentEngine.wouldYouRatherPool.filter { item in
            let catMatch = selectedCategory == nil || item.category == selectedCategory
            let absMatch = abs(item.absurdityLevel - targetAbsurdity) <= 1
            return catMatch && absMatch && item.id != currentPrompt.id
        }
        if let pick = matching.randomElement(), Bool.random() {
            currentPrompt = pick
        } else {
            currentPrompt = EntertainmentContentEngine.generateProceduralWouldYouRather(absurdity: targetAbsurdity)
        }
    }
}
