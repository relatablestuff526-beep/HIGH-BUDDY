import SwiftUI

public struct ModelLibraryView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var modelManager: AIModelManager
    @ObservedObject public var performanceMonitor: DevicePerformanceMonitor
    @ObservedObject public var store: PersistenceStore
    @ObservedObject public var benchmarkHistoryStore: BenchmarkHistoryStore
    public let modelLoadState: AIModelLoadState
    public let onPreloadActiveModel: () async -> Void
    public let onUnloadActiveModel: () async -> Void
    public let onSelectModel: (String) async -> Void
    public let onRunStrictBenchmark: (_ providerID: String, _ modelID: String, _ runsPerPrompt: Int, _ onProgress: @MainActor @escaping (Int, Int, String) -> Void) async -> AIBenchmarkRunSummary

    @State private var showConfigSheet = false
    @State private var showBenchmarkSheet = false
    @State private var actionNotice: String?

    public init(
        modelManager: AIModelManager,
        performanceMonitor: DevicePerformanceMonitor,
        store: PersistenceStore,
        benchmarkHistoryStore: BenchmarkHistoryStore,
        modelLoadState: AIModelLoadState,
        onPreloadActiveModel: @escaping () async -> Void,
        onUnloadActiveModel: @escaping () async -> Void,
        onSelectModel: @escaping (String) async -> Void,
        onRunStrictBenchmark: @escaping (_ providerID: String, _ modelID: String, _ runsPerPrompt: Int, _ onProgress: @MainActor @escaping (Int, Int, String) -> Void) async -> AIBenchmarkRunSummary
    ) {
        self.modelManager = modelManager
        self.performanceMonitor = performanceMonitor
        self.store = store
        self.benchmarkHistoryStore = benchmarkHistoryStore
        self.modelLoadState = modelLoadState
        self.onPreloadActiveModel = onPreloadActiveModel
        self.onUnloadActiveModel = onUnloadActiveModel
        self.onSelectModel = onSelectModel
        self.onRunStrictBenchmark = onRunStrictBenchmark
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                activeRuntimeCard
                deviceTelemetryCard

                if !modelManager.incompleteFilesDetected.isEmpty {
                    GlassCard(padding: 14, cornerRadius: 18, glowColor: HBTheme.amber) {
                        HStack {
                            Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                                .foregroundStyle(HBTheme.amber)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Incomplete Downloads Detected")
                                    .font(.caption.weight(.bold))
                                Text(modelManager.incompleteFilesDetected.joined(separator: ", "))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Clean Up") {
                                modelManager.cleanupIncompleteDownloads()
                            }
                            .font(.caption.weight(.bold))
                            .foregroundStyle(HBTheme.amber)
                        }
                    }
                }

                // Installed Models Section
                VStack(alignment: .leading, spacing: 10) {
                    Text("Installed Models (\(modelManager.installedModels.count))")
                        .font(HBTypography.sectionTitle)
                        .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                    if modelManager.installedModels.isEmpty {
                        GlassCard(padding: 16) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("No local GGUF model installed yet")
                                    .font(HBTypography.cardTitle)
                                Text("Download Qwen 3.5 4B (flagship) or Qwen 3.5 2B below to power private offline LLM conversations. Until a model is installed, HIGH BUDDY falls back transparently to on-device NLP.")
                                    .font(.caption)
                                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                            }
                        }
                    } else {
                        ForEach(modelManager.installedModels) { model in
                            modelCard(model)
                        }
                    }
                }

                // Available Models Section
                VStack(alignment: .leading, spacing: 10) {
                    Text("Available Open-Weight Models")
                        .font(HBTypography.sectionTitle)
                        .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                    ForEach(modelManager.catalog.filter { !(modelManager.states[$0.id]?.isInstalled ?? false) }) { model in
                        modelCard(model)
                    }
                }

                // Storage & Tools
                GlassCard(padding: 15, cornerRadius: 20) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Downloaded Model Storage", systemImage: "internaldrive.fill")
                                .font(HBTypography.cardTitle)
                            Spacer()
                            Text(ByteCountFormatter.string(fromByteCount: Int64(modelManager.totalDownloadedBytes), countStyle: .file))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(HBTheme.cyan)
                        }

                        HStack(spacing: 10) {
                            Button {
                                showConfigSheet = true
                            } label: {
                                Label("Generation Settings", systemImage: "slider.horizontal.3")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(HBTheme.violet))
                            }

                            Button {
                                showBenchmarkSheet = true
                            } label: {
                                Label("Run Benchmark", systemImage: "speedometer")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(HBTheme.cyan))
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
        .navigationTitle("Model Library")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showConfigSheet = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
                .accessibilityLabel("Model Configuration")
            }
        }
        .onAppear {
            modelManager.scanInstalledAndIncompleteModels()
            performanceMonitor.refresh()
        }
        .sheet(isPresented: $showConfigSheet) {
            ModelConfigurationSheet(store: store, performanceMonitor: performanceMonitor)
        }
        .sheet(isPresented: $showBenchmarkSheet) {
            AIBenchmarkView(
                modelManager: modelManager,
                historyStore: benchmarkHistoryStore,
                store: store,
                onRunStrictBenchmark: onRunStrictBenchmark
            )
        }
        .alert("Model Library", isPresented: Binding(get: { actionNotice != nil }, set: { if !$0 { actionNotice = nil } })) {
            Button("OK") { actionNotice = nil }
        } message: {
            Text(actionNotice ?? "")
        }
    }

    private var activeRuntimeCard: some View {
        let activeDesc = modelManager.activeModelDescriptor
        return GlassCard(padding: 18, cornerRadius: 24, glowColor: modelLoadState.isLoaded ? HBTheme.emerald : HBTheme.violet) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Active Local AI", systemImage: "cpu.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(HBTheme.cyan)
                    Spacer()
                    Text(LlamaCppRuntime.isNativeRuntimeCompiled ? "llama.cpp Metal" : "Simulator Fallback")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(LlamaCppRuntime.isNativeRuntimeCompiled ? HBTheme.emerald : HBTheme.amber)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill((LlamaCppRuntime.isNativeRuntimeCompiled ? HBTheme.emerald : HBTheme.amber).opacity(0.16)))
                }

                Text(activeDesc?.name ?? "No Model Selected")
                    .font(HBTypography.sectionTitle)
                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                Text("Status: \(modelLoadState.displayText)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(modelLoadState.isLoaded ? HBTheme.emerald : HBTheme.secondaryText(for: colorScheme))

                if case .loading(_, let progress) = modelLoadState {
                    if let progress {
                        ProgressView(value: progress)
                            .tint(HBTheme.cyan)
                    } else {
                        ProgressView()
                            .tint(HBTheme.cyan)
                    }
                }

                if let metrics = performanceMonitor.lastMetrics {
                    HStack(spacing: 14) {
                        metricBadge("Speed", String(format: "%.1f tok/s", metrics.tokensPerSecond), tint: HBTheme.emerald)
                        metricBadge("TTFT", String(format: "%.0f ms", metrics.timeToFirstTokenMs), tint: HBTheme.cyan)
                        metricBadge("Tokens", "\(metrics.generatedTokens)", tint: HBTheme.violet)
                    }
                }

                HStack(spacing: 10) {
                    if modelLoadState.isLoaded {
                        Button {
                            Task { await onUnloadActiveModel() }
                        } label: {
                            Label("Unload Model (Free RAM)", systemImage: "eject.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 12).fill(HBTheme.amber))
                        }
                    } else if modelManager.activeModelURL != nil {
                        Button {
                            Task { await onPreloadActiveModel() }
                        } label: {
                            Label("Preload into Memory", systemImage: "bolt.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 12).fill(HBTheme.emerald))
                        }
                    }
                }
            }
        }
    }

    private var deviceTelemetryCard: some View {
        let caps = performanceMonitor.capabilities
        return GlassCard(padding: 14, cornerRadius: 18) {
            HStack(spacing: 12) {
                metricBadge("Device RAM", String(format: "%.1f GB", caps.totalMemoryGB), tint: HBTheme.cyan)
                metricBadge("Thermal", caps.thermalDescription, tint: caps.thermalState == .nominal ? HBTheme.emerald : HBTheme.amber)
                metricBadge("Context", "\(store.settings.inferenceConfig.adapted(for: caps).contextLength)", tint: HBTheme.violet)
                metricBadge("GPU", caps.supportsMetal ? "Metal" : "CPU", tint: HBTheme.purple)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func metricBadge(_ title: String, _ value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
            Text(value)
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(tint)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func modelCard(_ model: AIModelDescriptor) -> some View {
        let state = modelManager.states[model.id] ?? .notInstalled
        let isActive = modelManager.activeModelID == model.id && state.isInstalled
        let compat = performanceMonitor.canComfortablyLoad(estimatedMemoryBytes: model.estimatedMemoryBytes)

        return GlassCard(padding: 16, cornerRadius: 20, glowColor: isActive ? HBTheme.emerald : nil) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(model.name)
                                .font(HBTypography.cardTitle)
                                .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                            if model.isFlagshipPrimary {
                                Text("PRIMARY")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(HBTheme.violet))
                            }
                        }
                        Text("\(model.family) • \(model.parameterCount) • \(model.quantization)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(HBTheme.cyan)
                    }
                    Spacer()
                    if isActive {
                        Label("Active", systemImage: "checkmark.seal.fill")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(HBTheme.emerald)
                    }
                }

                Text(model.description)
                    .font(.caption)
                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))

                HStack(spacing: 12) {
                    Label(model.formattedSize, systemImage: "arrow.down.circle")
                    Label(model.formattedRAM, systemImage: "memorychip")
                    Label(model.license, systemImage: "doc.text")
                }
                .font(.caption2)
                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))

                Text(compat.advisory)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(compat.compatible ? HBTheme.emerald : HBTheme.amber)

                Text("Source: \(model.sourceRepository)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                // State-specific Controls
                downloadControls(for: model, state: state, isActive: isActive)
            }
        }
    }

    @ViewBuilder
    private func downloadControls(for model: AIModelDescriptor, state: ModelDownloadState, isActive: Bool) -> some View {
        switch state {
        case .notInstalled:
            Button {
                modelManager.startDownload(modelID: model.id)
                HapticsManager.shared.tap()
            } label: {
                Label("Download (\(model.formattedSize))", systemImage: "arrow.down.to.line")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(HBTheme.violet))
            }

        case .downloading(let progress, let downloaded, let total):
            VStack(alignment: .leading, spacing: 6) {
                ProgressView(value: progress)
                    .tint(HBTheme.cyan)
                HStack {
                    Text("\(Int(progress * 100))% • \(ByteCountFormatter.string(fromByteCount: downloaded, countStyle: .file)) / \(ByteCountFormatter.string(fromByteCount: total, countStyle: .file))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(HBTheme.cyan)
                    Spacer()
                    Button("Pause") { modelManager.pauseDownload(modelID: model.id) }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(HBTheme.amber)
                    Button("Cancel") { modelManager.cancelDownload(modelID: model.id) }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(HBTheme.coral)
                }
            }

        case .paused(let progress, let hasResume):
            HStack(spacing: 10) {
                Text(hasResume ? "Paused (\(Int(progress * 100))%)" : "Paused")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(HBTheme.amber)
                Spacer()
                Button("Resume") { modelManager.resumeDownload(modelID: model.id) }
                    .buttonStyle(.borderedProminent)
                    .tint(HBTheme.emerald)
                    .controlSize(.small)
                Button("Cancel", role: .destructive) { modelManager.cancelDownload(modelID: model.id) }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

        case .verifying:
            HStack(spacing: 8) {
                ProgressView().scaleEffect(0.8).tint(HBTheme.emerald)
                Text("Verifying GGUF header & SHA-256 integrity...")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(HBTheme.emerald)
            }

        case .installed(let source, _, let hashLabel):
            HStack(spacing: 10) {
                Label("\(source.rawValue) • \(hashLabel)", systemImage: "checkmark.shield.fill")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(HBTheme.emerald)
                Spacer()
                if !isActive {
                    Button("Use Model") {
                        Task { await onSelectModel(model.id) }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(HBTheme.violet)
                    .controlSize(.small)
                }
                if source == .downloaded {
                    Button(role: .destructive) {
                        modelManager.deleteDownloadedModel(modelID: model.id)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

        case .failed(let message):
            VStack(alignment: .leading, spacing: 6) {
                Text(message)
                    .font(.caption2)
                    .foregroundStyle(HBTheme.coral)
                Button("Retry Download") {
                    modelManager.retryDownload(modelID: model.id)
                }
                .buttonStyle(.borderedProminent)
                .tint(HBTheme.amber)
                .controlSize(.small)
            }
        }
    }
}
