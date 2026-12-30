import SwiftUI

public struct TriviaGameView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var index: Int = 0
    @State private var selectedOption: Int? = nil
    @State private var score: Int = 0
    @State private var answeredCount: Int = 0

    private let questions = GameLogicEngines.triviaQuestions

    public init() {}

    public var body: some View {
        ScrollView {
            let q = questions[index % questions.count]
            VStack(spacing: 16) {
                GlassCard(padding: 14) {
                    HStack {
                        Label(q.category, systemImage: "lightbulb.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(HBTheme.amber)
                        Spacer()
                        Text("Score: \(score) / \(answeredCount)")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(HBTheme.emerald)
                    }
                }

                GlassCard(padding: 20, cornerRadius: 22) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(q.question)
                            .font(HBTypography.sectionTitle)

                        ForEach(Array(q.options.enumerated()), id: \.offset) { idx, option in
                            let isChosen = selectedOption == idx
                            let isCorrect = idx == q.correctIndex
                            let tint: Color = {
                                guard selectedOption != nil else { return HBTheme.elevatedSurface(for: colorScheme) }
                                if isCorrect { return HBTheme.emerald.opacity(0.28) }
                                if isChosen { return HBTheme.coral.opacity(0.28) }
                                return HBTheme.elevatedSurface(for: colorScheme)
                            }()

                            Button {
                                guard selectedOption == nil else { return }
                                selectedOption = idx
                                answeredCount += 1
                                if isCorrect {
                                    score += 1
                                    HapticsManager.shared.success()
                                } else {
                                    HapticsManager.shared.warning()
                                }
                            } label: {
                                HStack {
                                    Text(option)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                    Spacer()
                                    if selectedOption != nil && isCorrect {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(HBTheme.emerald)
                                    } else if isChosen && !isCorrect {
                                        Image(systemName: "xmark.circle.fill").foregroundStyle(HBTheme.coral)
                                    }
                                }
                                .padding(14)
                                .background(RoundedRectangle(cornerRadius: 14).fill(tint))
                            }
                            .buttonStyle(.plain)
                        }

                        if selectedOption != nil {
                            Text(q.explanation)
                                .font(.footnote)
                                .foregroundStyle(HBTheme.cyan)
                                .padding(.top, 4)
                        }
                    }
                }

                PrimaryActionButton("Next Question", systemImage: "arrow.right", palette: .emeraldPulse) {
                    selectedOption = nil
                    index = (index + 1) % questions.count
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: .emeraldPulse))
        .navigationTitle("Trivia")
        .navigationBarTitleDisplayMode(.inline)
    }
}
