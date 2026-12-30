import SwiftUI

public struct NumberGuessGameView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var target: Int = Int.random(in: 1...100)
    @State private var guessText: String = ""
    @State private var attempts: Int = 0
    @State private var feedback: String = "I'm thinking of a number between 1 and 100."
    @State private var won: Bool = false

    public init() {}

    public var body: some View {
        VStack(spacing: 18) {
            GlassCard(padding: 20, cornerRadius: 24, glowColor: won ? HBTheme.emerald : HBTheme.violet) {
                VStack(spacing: 10) {
                    Text("Attempts: \(attempts)")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(HBTheme.cyan)
                    Text(feedback)
                        .font(HBTypography.sectionTitle)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                }
                .frame(maxWidth: .infinity)
            }

            if !won {
                HStack(spacing: 10) {
                    TextField("1 - 100", text: $guessText)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                    Button("Guess") { submitGuess() }
                        .buttonStyle(.borderedProminent)
                        .tint(HBTheme.violet)
                }
            }

            PrimaryActionButton("New Mystery Number", systemImage: "arrow.clockwise", palette: .auroraViolet) {
                target = Int.random(in: 1...100)
                guessText = ""
                attempts = 0
                won = false
                feedback = "Fresh mystery number picked between 1 and 100!"
            }

            Spacer()
        }
        .padding()
        .background(AmbientGradientBackground(palette: .auroraViolet))
        .navigationTitle("Number Guess")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func submitGuess() {
        guard let guess = Int(guessText.trimmingCharacters(in: .whitespacesAndNewlines)), (1...100).contains(guess) else {
            feedback = "Enter a whole number from 1 to 100."
            return
        }
        attempts += 1
        switch GameLogicEngines.evaluateGuess(guess, target: target) {
        case .tooLow:
            feedback = "\(guess) is too low — aim higher!"
            HapticsManager.shared.tap(intensity: 0.4)
        case .tooHigh:
            feedback = "\(guess) is too high — aim lower!"
            HapticsManager.shared.tap(intensity: 0.4)
        case .correct:
            won = true
            feedback = "Spot on! \(target) in \(attempts) \(attempts == 1 ? "try" : "tries")!"
            HapticsManager.shared.success()
        }
        guessText = ""
    }
}
