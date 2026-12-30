import SwiftUI

public struct BreathingExerciseView: View {
    private enum BreathPhase: String {
        case inhale = "Breathe In"
        case hold = "Hold Gently"
        case exhale = "Slow Exhale"
    }

    @State private var isRunning = false
    @State private var phase: BreathPhase = .inhale
    @State private var secondsRemaining: Int = 4
    @State private var circleScale: CGFloat = 0.62
    @State private var cycleCount: Int = 0
    @State private var timerTask: Task<Void, Never>?

    public let reducedSensory: Bool

    public init(reducedSensory: Bool = false) {
        self.reducedSensory = reducedSensory
    }

    public var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 10)

            ZStack {
                Circle()
                    .fill(HBTheme.emerald.opacity(reducedSensory ? 0.08 : 0.16))
                    .frame(width: 240, height: 240)
                    .scaleEffect(circleScale)

                Circle()
                    .strokeBorder(HBTheme.emerald.opacity(0.6), lineWidth: 2)
                    .frame(width: 196, height: 196)
                    .scaleEffect(circleScale)

                VStack(spacing: 6) {
                    Text(isRunning ? phase.rawValue : "4-4-6 Breathing")
                        .font(HBTypography.sectionTitle)
                        .foregroundStyle(.white)
                    Text(isRunning ? "\(secondsRemaining)s" : "Tap Start when ready")
                        .font(.title3.monospacedDigit())
                        .foregroundStyle(HBTheme.emerald)
                }
            }
            .animation(reducedSensory ? .linear(duration: 0.4) : .easeInOut(duration: 3.8), value: circleScale)

            Text("Cycles completed: \(cycleCount)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.65))

            PrimaryActionButton(
                isRunning ? "Pause Breathing" : "Start Guided Breathing",
                systemImage: isRunning ? "pause.fill" : "wind",
                palette: .emeraldPulse
            ) {
                if isRunning { stop() } else { start() }
            }
            .padding(.horizontal)

            Spacer()
        }
        .padding()
        .background(AmbientGradientBackground(palette: .emeraldPulse, calmSubdued: true))
        .preferredColorScheme(.dark)
        .navigationTitle("Guided Breathing")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { stop() }
    }

    private func start() {
        isRunning = true
        timerTask?.cancel()
        timerTask = Task {
            while !Task.isCancelled {
                await runPhase(.inhale, seconds: 4, targetScale: 1.05)
                guard !Task.isCancelled else { break }
                await runPhase(.hold, seconds: 4, targetScale: 1.05)
                guard !Task.isCancelled else { break }
                await runPhase(.exhale, seconds: 6, targetScale: 0.62)
                guard !Task.isCancelled else { break }
                await MainActor.run { cycleCount += 1 }
            }
        }
    }

    private func runPhase(_ newPhase: BreathPhase, seconds: Int, targetScale: CGFloat) async {
        await MainActor.run {
            phase = newPhase
            circleScale = targetScale
            if !reducedSensory {
                HapticsManager.shared.playBreathingPulse(duration: 0.35, intensity: newPhase == .exhale ? 0.25 : 0.45)
            }
        }
        for s in stride(from: seconds, through: 1, by: -1) {
            guard !Task.isCancelled else { return }
            await MainActor.run { secondsRemaining = s }
            try? await Task.sleep(nanoseconds: 1_000_000_000)
        }
    }

    private func stop() {
        timerTask?.cancel()
        timerTask = nil
        isRunning = false
        circleScale = 0.62
    }
}
