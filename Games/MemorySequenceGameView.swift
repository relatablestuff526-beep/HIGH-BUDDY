import SwiftUI

public struct MemorySequenceGameView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var sequence: [Int] = []
    @State private var playerStep: Int = 0
    @State private var activePad: Int? = nil
    @State private var isShowingSequence = false
    @State private var statusText = "Tap Start to watch the glowing pattern."
    @State private var bestRound: Int = 0

    private let pads: [(color: Color, icon: String, label: String)] = [
        (HBTheme.violet, "sparkles", "Violet"),
        (HBTheme.cyan, "drop.fill", "Cyan"),
        (HBTheme.emerald, "leaf.fill", "Emerald"),
        (HBTheme.amber, "sun.max.fill", "Amber")
    ]

    public init() {}

    public var body: some View {
        VStack(spacing: 20) {
            GlassCard(padding: 14) {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Round \(sequence.count)")
                            .font(HBTypography.cardTitle)
                        Text(statusText)
                            .font(.caption)
                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                    }
                    Spacer()
                    Text("Best: \(bestRound)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(HBTheme.emerald)
                }
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                ForEach(0..<4, id: \.self) { idx in
                    let pad = pads[idx]
                    let lit = activePad == idx
                    Button {
                        handleTap(idx)
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: pad.icon)
                                .font(.system(size: 32))
                            Text(pad.label)
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 130)
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(pad.color.opacity(lit ? 1.0 : 0.35))
                                .shadow(color: lit ? pad.color.opacity(0.85) : .clear, radius: 18)
                        )
                        .scaleEffect(lit ? 1.04 : 1.0)
                        .animation(.easeOut(duration: 0.14), value: lit)
                    }
                    .buttonStyle(.plain)
                    .disabled(isShowingSequence || sequence.isEmpty)
                }
            }

            PrimaryActionButton(sequence.isEmpty ? "Start Memory Challenge" : "Restart", systemImage: "play.fill", palette: .cyanNebula) {
                startNewGame()
            }

            Spacer()
        }
        .padding()
        .background(AmbientGradientBackground(palette: .cyanNebula))
        .navigationTitle("Memory Pulse")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func startNewGame() {
        sequence = [Int.random(in: 0..<4)]
        playerStep = 0
        playSequence()
    }

    private func playSequence() {
        isShowingSequence = true
        statusText = "Watch the glow..."
        Task {
            try? await Task.sleep(nanoseconds: 450_000_000)
            for idx in sequence {
                await MainActor.run {
                    activePad = idx
                    HapticsManager.shared.tap(intensity: 0.5)
                }
                try? await Task.sleep(nanoseconds: 450_000_000)
                await MainActor.run { activePad = nil }
                try? await Task.sleep(nanoseconds: 180_000_000)
            }
            await MainActor.run {
                isShowingSequence = false
                playerStep = 0
                statusText = "Your turn! Repeat the sequence."
            }
        }
    }

    private func handleTap(_ idx: Int) {
        activePad = idx
        HapticsManager.shared.tap(intensity: 0.6)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            if activePad == idx { activePad = nil }
        }

        if idx == sequence[playerStep] {
            playerStep += 1
            if playerStep == sequence.count {
                bestRound = max(bestRound, sequence.count)
                statusText = "Nice! Adding one more..."
                HapticsManager.shared.success()
                sequence.append(Int.random(in: 0..<4))
                playSequence()
            }
        } else {
            HapticsManager.shared.warning()
            statusText = "Oops — you reached Round \(sequence.count)! Tap Restart to play again."
            sequence = []
        }
    }
}
