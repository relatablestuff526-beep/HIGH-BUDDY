import SwiftUI

public struct AIBenchmarkView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @ObservedObject public var modelManager: AIModelManager
    @ObservedObject public var historyStore: BenchmarkHistoryStore
    public let store: PersistenceStore
    public let onRunStrictBenchmark: (_ providerID: String, _ modelID: String, _ runsPerPrompt: Int, _ onProgress: @MainActor @escaping (Int, Int, String) -> Void) async -> AIBenchmarkRunSummary

    @State private var selectedProviderID: String = "llamacpp.local"
    @State private var selectedModelID: String
    @State private var runsPerPrompt: Int = 1
    @State private var isRunning = false
    @State private var progressCompleted = 0
    @State private var progressTotal = AIBenchmarkSuite.prompts.count
    @State private var currentStageLabel = ""
    @State private var latestSummary: AIBenchmarkRunSummary?
    @State private var showComparison = false

    private let providerOptions: [(id: String, name: String)] = [
        ("llamacpp.local", "Local LLM (llama.cpp + Metal)"),
        ("apple.foundation_models", "Apple Foundation Models (Optional)"),
        ("apple.natural_language", "Apple NaturalLanguage (NLP Baseline)")
    ]

    public init(
        modelManager: AIModelManager,
        historyStore: BenchmarkHistoryStore,
        store: PersistenceStore,
        onRunStrictBenchmark: @escaping (_ providerID: String, _ modelID: String, _ runsPerPrompt: Int, _ onProgress: @MainActor @escaping (Int, Int, String) -> Void) async -> AIBenchmarkRunSummary
    ) {
        self.modelManager = modelManager
        self.historyStore = historyStore
        self.store = store
        self.onRunStrictBenchmark = onRunStrictBenchmark
        self._selectedModelID = State(initialValue: modelManager.activeModelID)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    GlassCard(padding: 16, cornerRadius: 20, glowColor: HBTheme.cyan) {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Strict 12-Category Benchmark Suite", systemImage: "speedometer")
                                .font(HBTypography.cardTitle)
                                .foregroundStyle(HBTheme.cyan)

                            Text("Every prompt runs strictly against your explicitly selected provider & model — zero silent fallback routing, zero fabricated metrics.")
                                .font(.caption)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))

                            Picker("Provider", selection: $selectedProviderID) {
                                ForEach(providerOptions, id: \.id) { opt in
                                    Text(opt.name).tag(opt.id)
                                }
                            }
                            .pickerStyle(.menu)

                            if selectedProviderID == "llamacpp.local" {
                                Picker("Model", selection: $selectedModelID) {
                                    ForEach(modelManager.catalog) { model in
                                        let installedTag = modelManager.isInstalled(modelID: model.id) ? "Installed" : "Not Downloaded"
                                        Text("\(model.name) [\(installedTag)]").tag(model.id)
                                    }
                                }
                                .pickerStyle(.menu)
                            }

                            Picker("Runs per prompt", selection: $runsPerPrompt) {
                                Text("1 Run (12 evals)").tag(1)
                                Text("2 Runs (24 evals)").tag(2)
                                Text("3 Runs (36 evals)").tag(3)
                            }
                            .pickerStyle(.segmented)

                            if isRunning {
                                VStack(alignment: .leading, spacing: 4) {
                                    ProgressView(value: Double(progressCompleted), total: Double(max(1, progressTotal)))
                                        .tint(HBTheme.emerald)
                                    Text("\(progressCompleted)/\(progressTotal) • \(currentStageLabel)")
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(HBTheme.emerald)
                                }
                            }

                            PrimaryActionButton(
                                isRunning ? "Evaluating..." : "Run Strict Benchmark Suite",
                                systemImage: "play.fill",
                                palette: .cyanNebula,
                                isLoading: isRunning
                            ) {
                                Task {
                                    isRunning = true
                                    progressCompleted = 0
                                    progressTotal = AIBenchmarkSuite.prompts.count * runsPerPrompt
                                    let modelToUse = selectedProviderID == "llamacpp.local" ? selectedModelID : selectedProviderID
                                    let summary = await onRunStrictBenchmark(selectedProviderID, modelToUse, runsPerPrompt) { done, total, label in
                                        progressCompleted = done
                                        progressTotal = total
                                        currentStageLabel = label
                                    }
                                    latestSummary = summary
                                    historyStore.save(summary)
                                    isRunning = false
                                }
                            }
                        }
                    }

                    if let summary = latestSummary {
                        summaryBanner(summary)

                        ForEach(summary.results) { res in
                            GlassCard(padding: 14, cornerRadius: 18, glowColor: res.errorMessage != nil ? HBTheme.coral : (res.passedQualityChecks ? HBTheme.emerald : HBTheme.amber)) {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text("\(res.category) (Run \(res.runIndex))")
                                            .font(.caption.weight(.bold))
                                        Spacer()
                                        Text(res.errorMessage != nil ? "Error" : (res.passedQualityChecks ? "Pass" : "Review"))
                                            .font(.caption2.weight(.bold))
                                            .foregroundStyle(res.errorMessage != nil ? HBTheme.coral : (res.passedQualityChecks ? HBTheme.emerald : HBTheme.amber))
                                    }

                                    Text("Provider: \(res.actualProviderID) • Model: \(res.selectedModelID)")
                                        .font(.caption2)
                                        .foregroundStyle(HBTheme.cyan)

                                    if let err = res.errorMessage {
                                        Text(err)
                                            .font(.caption)
                                            .foregroundStyle(HBTheme.coral)
                                    } else {
                                        HStack(spacing: 10) {
                                            Text(String(format: "TTFT %.0fms", res.timeToFirstTokenMs))
                                            Text(String(format: "%.1f t/s", res.tokensPerSecond))
                                            Text("\(res.inputTokenCount)→\(res.outputTokenCount) tok")
                                            Text("\(res.peakMemoryMB) MB")
                                        }
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(HBTheme.emerald)

                                        Text("Thermal: \(res.thermalState) • Accuracy: \(Int(res.accuracyScore * 100))%")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)

                                        Text(res.responsePreview)
                                            .font(.caption)
                                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                            .lineLimit(4)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding()
            }
            .background(
                AmbientGradientBackground(
                    palette: store.settings.accentPalette,
                    intensity: store.settings.animationIntensity
                )
            )
            .navigationTitle("Model Benchmarks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showComparison = true
                    } label: {
                        Label("Compare", systemImage: "chart.bar.xaxis")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showComparison) {
                NavigationStack {
                    ModelComparisonView(historyStore: historyStore)
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Button("Done") { showComparison = false }
                            }
                        }
                }
            }
        }
    }

    private func summaryBanner(_ summary: AIBenchmarkRunSummary) -> some View {
        GlassCard(padding: 15, cornerRadius: 20, glowColor: summary.errorCount == 0 ? HBTheme.emerald : HBTheme.amber) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Overall Summary — \(summary.selectedModelName)")
                    .font(HBTypography.cardTitle)
                HStack(spacing: 12) {
                    Text("Pass: \(summary.passedCount)/\(summary.results.count)")
                    Text(String(format: "Avg TTFT: %.0fms", summary.averageTTFTMs))
                    Text(String(format: "Avg: %.1f tok/s", summary.averageTokensPerSecond))
                }
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(HBTheme.emerald)
                Text("Peak RAM: \(summary.peakMemoryMB) MB • Errors: \(summary.errorCount)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
