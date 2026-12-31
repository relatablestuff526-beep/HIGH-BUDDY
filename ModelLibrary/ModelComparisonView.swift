import SwiftUI

public struct ModelComparisonView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var historyStore: BenchmarkHistoryStore

    public init(historyStore: BenchmarkHistoryStore) {
        self.historyStore = historyStore
    }

    private var latestByModelAndProvider: [AIBenchmarkRunSummary] {
        var seen = Set<String>()
        var unique: [AIBenchmarkRunSummary] = []
        for summary in historyStore.summaries {
            let key = "\(summary.selectedProviderID)|\(summary.selectedModelID)"
            if !seen.contains(key) {
                seen.insert(key)
                unique.append(summary)
            }
        }
        return unique
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if latestByModelAndProvider.isEmpty {
                    GlassCard(padding: 20, cornerRadius: 20) {
                        VStack(spacing: 10) {
                            Image(systemName: "chart.bar.xaxis")
                                .font(.largeTitle)
                                .foregroundStyle(HBTheme.cyan)
                            Text("No Benchmark Runs Recorded Yet")
                                .font(HBTypography.cardTitle)
                            Text("Run the 12-category evaluation suite on one or more installed models to compare real TTFT, tokens/sec, peak RAM, and pass rate side-by-side.")
                                .font(.caption)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    ForEach(latestByModelAndProvider) { summary in
                        GlassCard(padding: 16, cornerRadius: 20, glowColor: summary.errorCount == 0 ? HBTheme.emerald : HBTheme.amber) {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(summary.selectedModelName)
                                            .font(HBTypography.cardTitle)
                                        Text("Provider: \(summary.selectedProviderID) • \(summary.runsPerPrompt) run(s)/prompt")
                                            .font(.caption2)
                                            .foregroundStyle(HBTheme.cyan)
                                    }
                                    Spacer()
                                    Text("\(Int(summary.passRate * 100))% Pass")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(summary.passRate >= 0.75 ? HBTheme.emerald : HBTheme.amber)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Capsule().fill((summary.passRate >= 0.75 ? HBTheme.emerald : HBTheme.amber).opacity(0.16)))
                                }

                                HStack(spacing: 12) {
                                    statCell("Avg TTFT", String(format: "%.0f ms", summary.averageTTFTMs), tint: HBTheme.cyan)
                                    statCell("Avg Speed", String(format: "%.1f tok/s", summary.averageTokensPerSecond), tint: HBTheme.emerald)
                                    statCell("Peak RAM", "\(summary.peakMemoryMB) MB", tint: HBTheme.violet)
                                    statCell("Accuracy", "\(Int(summary.averageAccuracy * 100))%", tint: HBTheme.purple)
                                }

                                if summary.errorCount > 0 {
                                    Text("\(summary.errorCount) benchmark item(s) failed or were unavailable on this target (no silent fallback used).")
                                        .font(.caption2)
                                        .foregroundStyle(HBTheme.amber)
                                }

                                Text("Recorded \(DateFormatting.relativeDate(summary.timestamp))")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Button(role: .destructive) {
                        historyStore.clearAll()
                    } label: {
                        Label("Clear Comparison History", systemImage: "trash")
                            .font(.caption.weight(.semibold))
                    }
                    .padding(.top, 8)
                }
            }
            .padding()
        }
        .navigationTitle("Model Comparison")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func statCell(_ label: String, _ value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(tint)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
