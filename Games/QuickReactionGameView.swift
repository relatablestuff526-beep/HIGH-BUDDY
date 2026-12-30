import SwiftUI

public struct QuickReactionGameView: View {
    private enum Phase {
        case ready
        case waiting
        case go
        case result
        case tooEarly
    }

    @State private var phase: Phase = .ready
    @State private var goTime: Date?
    @State private var lastMs: Int?
    @State private var bestMs: Int?
    @State private var waitTask: Task<Void, Never>?

    public init() {}

    public var body: some View {
        VStack(spacing: 20) {
            GlassCard(padding: 14) {
                HStack {
                    Text("Reaction Speed")
                        .font(HBTypography.cardTitle)
                    Spacer()
                    Text(bestMs.map { "Best: \($0) ms" } ?? "Best: —")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(HBTheme.emerald)
                }
            }

            Button {
                handleTap()
            } label: {
                VStack(spacing: 12) {
                    Image(systemName: iconName)
                        .font(.system(size: 48))
                    Text(titleText)
                        .font(HBTypography.heroTitle)
                    Text(subtitleText)
                        .font(.subheadline)
                        .opacity(0.85)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 300)
                .background(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(padColor)
                        .shadow(color: padColor.opacity(0.45), radius: 22)
                )
            }
            .buttonStyle(.plain)

            Spacer()
        }
        .padding()
        .background(AmbientGradientBackground(palette: .emeraldPulse))
        .navigationTitle("Quick Reaction")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { waitTask?.cancel() }
    }

    private var padColor: Color {
        switch phase {
        case .ready: return HBTheme.violet
        case .waiting: return HBTheme.graphiteElevated
        case .go: return HBTheme.emerald
        case .result: return HBTheme.cyan
        case .tooEarly: return HBTheme.amber
        }
    }

    private var iconName: String {
        switch phase {
        case .ready: return "bolt.circle.fill"
        case .waiting: return "hourglass"
        case .go: return "hand.tap.fill"
        case .result: return "stopwatch.fill"
        case .tooEarly: return "exclamationmark.circle.fill"
        }
    }

    private var titleText: String {
        switch phase {
        case .ready: return "Tap to Start"
        case .waiting: return "Wait for Emerald..."
        case .go: return "TAP NOW!"
        case .result: return "\(lastMs ?? 0) ms"
        case .tooEarly: return "Too Early!"
        }
    }

    private var subtitleText: String {
        switch phase {
        case .ready: return "Test your reflex when the card lights up green."
        case .waiting: return "Steady... don't jump the glow."
        case .go: return "Quick!"
        case .result: return "Tap again for another round."
        case .tooEarly: return "Tap to try again."
        }
    }

    private func handleTap() {
        switch phase {
        case .ready, .result, .tooEarly:
            phase = .waiting
            waitTask?.cancel()
            let delay = UInt64.random(in: 1_400_000_000...3_800_000_000)
            waitTask = Task {
                try? await Task.sleep(nanoseconds: delay)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    goTime = Date()
                    phase = .go
                    HapticsManager.shared.tap(intensity: 0.7)
                }
            }
        case .waiting:
            waitTask?.cancel()
            phase = .tooEarly
            HapticsManager.shared.warning()
        case .go:
            if let start = goTime {
                let ms = max(1, Int(Date().timeIntervalSince(start) * 1000))
                lastMs = ms
                if let currentBest = bestMs {
                    bestMs = min(currentBest, ms)
                } else {
                    bestMs = ms
                }
            }
            phase = .result
            HapticsManager.shared.success()
        }
    }
}
