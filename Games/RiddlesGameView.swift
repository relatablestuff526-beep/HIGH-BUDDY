import SwiftUI

public struct RiddlesGameView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var index: Int = 0
    @State private var guess: String = ""
    @State private var showHint = false
    @State private var solved = false
    @State private var feedback: String?

    private let riddles = GameLogicEngines.riddles

    public init() {}

    public var body: some View {
        ScrollView {
            let riddle = riddles[index % riddles.count]
            VStack(spacing: 16) {
                GlassCard(padding: 20, cornerRadius: 24, glowColor: solved ? HBTheme.emerald : HBTheme.purple) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("RIDDLE \((index % riddles.count) + 1) OF \(riddles.count)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(HBTheme.cyan)

                        Text(riddle.question)
                            .font(HBTypography.sectionTitle)

                        if showHint {
                            Text("Hint: \(riddle.hint)")
                                .font(.footnote)
                                .foregroundStyle(HBTheme.amber)
                        }

                        if let feedback {
                            Text(feedback)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(solved ? HBTheme.emerald : HBTheme.coral)
                        }
                    }
                }

                HStack(spacing: 10) {
                    TextField("Your answer...", text: $guess)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { checkAnswer(riddle) }
                    Button("Check") { checkAnswer(riddle) }
                        .buttonStyle(.borderedProminent)
                        .tint(HBTheme.purple)
                }

                HStack(spacing: 12) {
                    Button("Show Hint") { showHint = true }
                        .buttonStyle(.bordered)
                    Button("Reveal Answer") {
                        solved = true
                        feedback = "Answer: \(riddle.displayAnswer)"
                    }
                    .buttonStyle(.bordered)
                    Spacer()
                    Button("Next Riddle") {
                        index = (index + 1) % riddles.count
                        guess = ""
                        showHint = false
                        solved = false
                        feedback = nil
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(HBTheme.cyan)
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: .twilightPrism))
        .navigationTitle("Riddles")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func checkAnswer(_ riddle: GameLogicEngines.Riddle) {
        if GameLogicEngines.checkRiddleAnswer(guess, riddle: riddle) {
            solved = true
            feedback = "Nailed it! \(riddle.displayAnswer)."
            HapticsManager.shared.success()
        } else {
            feedback = "Not quite — try another guess or peek at the hint!"
            HapticsManager.shared.tap(intensity: 0.4)
        }
    }
}
