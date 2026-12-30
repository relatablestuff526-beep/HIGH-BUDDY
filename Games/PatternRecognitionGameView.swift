import SwiftUI

public struct PatternRecognitionGameView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var index: Int = 0
    @State private var picked: String? = nil
    @State private var streak: Int = 0

    private let puzzles = GameLogicEngines.patternPuzzles

    public init() {}

    public var body: some View {
        ScrollView {
            let puzzle = puzzles[index % puzzles.count]
            VStack(spacing: 18) {
                GlassCard(padding: 18, cornerRadius: 24, glowColor: HBTheme.cyan) {
                    VStack(spacing: 14) {
                        HStack {
                            Text("What comes next?")
                                .font(HBTypography.cardTitle)
                            Spacer()
                            Text("Streak: \(streak)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(HBTheme.emerald)
                        }

                        HStack(spacing: 8) {
                            ForEach(Array(puzzle.sequence.enumerated()), id: \.offset) { _, token in
                                Text(token)
                                    .font(.headline.bold())
                                    .foregroundStyle(token == "?" ? HBTheme.cyan : HBTheme.primaryText(for: colorScheme))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(token == "?" ? HBTheme.cyan.opacity(0.18) : HBTheme.elevatedSurface(for: colorScheme))
                                    )
                            }
                        }

                        if let picked {
                            let correct = picked == puzzle.correctOption
                            Text(correct ? "Correct! \(puzzle.ruleExplanation)" : "The answer is \(puzzle.correctOption). \(puzzle.ruleExplanation)")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(correct ? HBTheme.emerald : HBTheme.amber)
                        }
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(puzzle.options, id: \.self) { option in
                        Button {
                            guard picked == nil else { return }
                            picked = option
                            if option == puzzle.correctOption {
                                streak += 1
                                HapticsManager.shared.success()
                            } else {
                                streak = 0
                                HapticsManager.shared.warning()
                            }
                        } label: {
                            Text(option)
                                .font(.title3.bold())
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(picked == option
                                              ? (option == puzzle.correctOption ? HBTheme.emerald : HBTheme.coral)
                                              : HBTheme.violet)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                PrimaryActionButton("Next Pattern", systemImage: "arrow.right", palette: .cyanNebula) {
                    picked = nil
                    index = (index + 1) % puzzles.count
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: .cyanNebula))
        .navigationTitle("Pattern Recognition")
        .navigationBarTitleDisplayMode(.inline)
    }
}
