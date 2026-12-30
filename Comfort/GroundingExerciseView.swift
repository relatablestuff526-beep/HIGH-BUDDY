import SwiftUI

public struct GroundingExerciseView: View {
    private struct GroundingStep: Identifiable {
        let id: Int
        let count: Int
        let sense: String
        let prompt: String
        let sfSymbol: String
    }

    private let steps: [GroundingStep] = [
        GroundingStep(id: 0, count: 5, sense: "See", prompt: "Look slowly around the room and notice 5 calm details — a shadow, a color, a lamp, a texture.", sfSymbol: "eye.fill"),
        GroundingStep(id: 1, count: 4, sense: "Touch", prompt: "Feel 4 physical sensations right now — your feet on the floor, a soft blanket, your hands resting.", sfSymbol: "hand.raised.fill"),
        GroundingStep(id: 2, count: 3, sense: "Hear", prompt: "Listen gently for 3 sounds — even a quiet hum, distant traffic, or your own breath.", sfSymbol: "ear.fill"),
        GroundingStep(id: 3, count: 2, sense: "Smell", prompt: "Notice 2 subtle scents nearby — fresh air, soap, tea, or clean fabric.", sfSymbol: "wind"),
        GroundingStep(id: 4, count: 1, sense: "Anchor", prompt: "Take 1 slow sip of water or say one reassuring sentence: 'Right here, right now, I am safe.'", sfSymbol: "heart.fill")
    ]

    @State private var currentStepIndex: Int = 0
    @State private var completed = false

    public init() {}

    public var body: some View {
        VStack(spacing: 20) {
            ProgressView(value: Double(currentStepIndex + (completed ? 1 : 0)), total: Double(steps.count))
                .tint(HBTheme.emerald)

            if completed {
                GlassCard(padding: 24, cornerRadius: 24, glowColor: HBTheme.emerald) {
                    VStack(spacing: 14) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 46))
                            .foregroundStyle(HBTheme.emerald)
                        Text("You Did Great")
                            .font(HBTypography.sectionTitle)
                            .foregroundStyle(.white)
                        Text("Notice if your shoulders feel even a little softer than a minute ago. You can repeat this anytime.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                }

                PrimaryActionButton("Do It Again", systemImage: "arrow.counterclockwise", palette: .emeraldPulse) {
                    currentStepIndex = 0
                    completed = false
                }
            } else {
                let step = steps[currentStepIndex]
                GlassCard(padding: 24, cornerRadius: 24, glowColor: HBTheme.cyan) {
                    VStack(spacing: 16) {
                        Image(systemName: step.sfSymbol)
                            .font(.system(size: 40))
                            .foregroundStyle(HBTheme.emerald)
                            .padding(16)
                            .background(Circle().fill(HBTheme.emerald.opacity(0.15)))

                        Text("\(step.count) Things You Can \(step.sense)")
                            .font(HBTypography.sectionTitle)
                            .foregroundStyle(.white)

                        Text(step.prompt)
                            .font(.body)
                            .foregroundStyle(.white.opacity(0.82))
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                    }
                    .frame(maxWidth: .infinity)
                }

                PrimaryActionButton(
                    currentStepIndex == steps.count - 1 ? "Finish Grounding" : "Next Sense",
                    systemImage: "arrow.right",
                    palette: .emeraldPulse
                ) {
                    HapticsManager.shared.tap(intensity: 0.4)
                    if currentStepIndex < steps.count - 1 {
                        currentStepIndex += 1
                    } else {
                        completed = true
                        HapticsManager.shared.success()
                    }
                }
            }

            Spacer()
        }
        .padding()
        .background(AmbientGradientBackground(palette: .emeraldPulse, calmSubdued: true))
        .preferredColorScheme(.dark)
        .navigationTitle("5-4-3-2-1 Grounding")
        .navigationBarTitleDisplayMode(.inline)
    }
}
