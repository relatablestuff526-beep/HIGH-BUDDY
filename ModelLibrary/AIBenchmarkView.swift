import SwiftUI

public struct AIBenchmarkView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    public let activeModelName: String
    public let onRunBenchmark: () async -> [AIBenchmarkResult]

    @State private var isRunning = false
    @State private var results: [AIBenchmarkResult] = []

    public init(activeModelName: String, onRunBenchmark: @escaping () async -> [AIBenchmarkResult]) {
        self.activeModelName = activeModelName
        self.onRunBenchmark = onRunBenchmark
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    GlassCard(padding: 16, cornerRadius: 20, glowColor: HBTheme.cyan) {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Internal AI Benchmark Suite", systemImage: "speedometer")
                                .font(HBTypography.cardTitle)
                                .foregroundStyle(HBTheme.cyan)
                            Text("Evaluates \(activeModelName) across \(AIBenchmarkSuite.prompts.count) standardized prompts (Conversational Naturalness, Multi-Step Reasoning, Uncertainty Handling, Instruction Following) measuring TTFT, tok/s, thermal state, and memory.")
                                .font(.caption)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))

                            PrimaryActionButton(isRunning ? "Running Evaluation..." : "Run Evaluation Suite", systemImage: "play.fill", palette: .cyanNebula, isLoading: isRunning) {
                                Task {
                                    isRunning = true
                                    results = await onRunBenchmark()
                                    isRunning = false
                                }
                            }
                        }
                    }

                    ForEach(results) { res in
                        GlassCard(padding: 14, cornerRadius: 18, glowColor: res.passedQualityChecks ? HBTheme.emerald : HBTheme.amber) {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(res.category)
                                        .font(.subheadline.weight(.bold))
                                    Spacer()
                                    Label(res.responseSource.badgeLabel, systemImage: res.responseSource.sfSymbol)
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(HBTheme.cyan)
                                }
                                HStack(spacing: 12) {
                                    Text(String(format: "TTFT: %.0f ms", res.timeToFirstTokenMs))
                                    Text(String(format: "%.1f tok/s", res.tokensPerSecond))
                                    Text("Thermal: \(res.thermalState)")
                                }
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(HBTheme.emerald)

                                Text(res.responsePreview)
                                    .font(.caption)
                                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                    .lineLimit(4)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(AmbientGradientBackground(palette: .cyanNebula))
            .navigationTitle("Model Benchmark")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
