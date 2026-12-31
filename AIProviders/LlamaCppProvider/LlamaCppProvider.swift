import Foundation

/// Primary local LLM provider powered by llama.cpp with Metal acceleration.
/// Coordinates AIModelManager, LlamaCppRuntime, and DevicePerformanceMonitor.
public final class LlamaCppProvider: AIProvider, @unchecked Sendable {
    public let id = "llamacpp.local"
    public let displayName = "Local LLM (llama.cpp + Metal)"
    public let responseSource: ResponseSource = .localLLM

    private let runtime: LlamaCppRuntime
    private let modelManager: AIModelManager
    private let performanceMonitor: DevicePerformanceMonitor
    private let loadStateCallback: (@MainActor @Sendable (AIModelLoadState) -> Void)?

    public init(
        runtime: LlamaCppRuntime = LlamaCppRuntime(),
        modelManager: AIModelManager,
        performanceMonitor: DevicePerformanceMonitor,
        onLoadStateChanged: (@MainActor @Sendable (AIModelLoadState) -> Void)? = nil
    ) {
        self.runtime = runtime
        self.modelManager = modelManager
        self.performanceMonitor = performanceMonitor
        self.loadStateCallback = onLoadStateChanged
    }

    public var availability: AIProviderAvailability {
        guard LlamaCppRuntime.isNativeRuntimeCompiled else {
            return .unavailable(reason: "Native Metal llama.cpp XCFramework runs on physical arm64 iOS devices (Simulator uses fallback).")
        }
        return .available
    }

    public func preloadActiveModel(config: AIInferenceConfiguration) async throws {
        let (descriptor, fileURL, caps) = await MainActor.run {
            (
                modelManager.activeModelDescriptor,
                modelManager.activeModelURL,
                performanceMonitor.capabilities
            )
        }
        guard let descriptor, let fileURL else {
            await notifyLoadState(.unloaded)
            throw LlamaCppRuntimeError.modelFileNotFound("No installed GGUF model selected.")
        }
        try await loadSpecificModel(descriptor: descriptor, fileURL: fileURL, config: config, capabilities: caps)
    }

    public func loadSpecificModel(
        descriptor: AIModelDescriptor,
        fileURL: URL,
        config: AIInferenceConfiguration,
        capabilities: DeviceCapabilities
    ) async throws {
        let compatibility = await MainActor.run {
            performanceMonitor.canComfortablyLoad(estimatedMemoryBytes: descriptor.estimatedMemoryBytes)
        }
        if !compatibility.compatible {
            await notifyLoadState(.failed(compatibility.advisory))
            throw LlamaCppRuntimeError.failedToLoadModel("\(descriptor.name): \(compatibility.advisory)")
        }

        await notifyLoadState(.loading(modelName: descriptor.name, progress: 0.05))
        do {
            let loaded = try await runtime.loadModel(
                descriptor: descriptor,
                fileURL: fileURL,
                config: config,
                capabilities: capabilities
            ) { [weak self] progress in
                await self?.notifyLoadState(.loading(modelName: descriptor.name, progress: progress))
            }
            await notifyLoadState(.loaded(modelName: descriptor.name, memoryMB: loaded.memoryMB, usesMetal: loaded.usesMetal))
        } catch {
            await notifyLoadState(.failed(error.localizedDescription))
            throw error
        }
    }

    public func generateReply(
        context: AIRequestContext,
        onPartialToken: (@Sendable (String) async -> Void)?
    ) async throws -> AIGenerationResult {
        guard LlamaCppRuntime.isNativeRuntimeCompiled else {
            throw LlamaCppRuntimeError.frameworkUnavailableOnTarget
        }

        let (descriptor, fileURL, caps) = await MainActor.run {
            (
                modelManager.activeModelDescriptor,
                modelManager.activeModelURL,
                performanceMonitor.capabilities
            )
        }
        guard let descriptor, let fileURL else {
            throw LlamaCppRuntimeError.modelFileNotFound("Download or select a model in Model Library.")
        }

        return try await generateWithModel(
            descriptor: descriptor,
            fileURL: fileURL,
            capabilities: caps,
            context: context,
            onPartialToken: onPartialToken
        )
    }

    /// Strict generation path targeting an explicit model descriptor & fileURL (used by Benchmarking and Model Comparison).
    /// Never silently switches models or falls back to another provider.
    public func generateWithModel(
        descriptor: AIModelDescriptor,
        fileURL: URL,
        capabilities: DeviceCapabilities,
        context: AIRequestContext,
        onPartialToken: (@Sendable (String) async -> Void)? = nil
    ) async throws -> AIGenerationResult {
        guard LlamaCppRuntime.isNativeRuntimeCompiled else {
            throw LlamaCppRuntimeError.frameworkUnavailableOnTarget
        }

        let adaptedConfig = context.inferenceConfig.adapted(for: capabilities)
        let alreadyLoaded = await runtime.isModelLoaded(modelID: descriptor.id)
        if !alreadyLoaded {
            try await loadSpecificModel(
                descriptor: descriptor,
                fileURL: fileURL,
                config: adaptedConfig,
                capabilities: capabilities
            )
        }

        let output = try await runtime.generate(
            descriptor: descriptor,
            messages: context.formattedMessages,
            config: adaptedConfig,
            useDeliberateReasoning: context.useDeliberateReasoning
        ) { visible, _ in
            await onPartialToken?(visible)
        }

        await MainActor.run {
            performanceMonitor.recordMetrics(output.metrics)
        }

        let mood: CompanionMood = {
            if context.isComfortMode { return .supportive }
            if context.personality.id == BuiltInPersonality.chillCompanion.rawValue { return .relaxed }
            return .happy
        }()

        return AIGenerationResult(
            text: output.text.isEmpty ? "Hmm, my thoughts drifted for a second — say that again?" : output.text,
            source: .localLLM,
            suggestedMood: mood,
            metrics: output.metrics
        )
    }

    public func cancelActiveGeneration() async {
        await runtime.requestCancellation()
    }

    public func unloadResources() async {
        await runtime.unloadModel()
        await notifyLoadState(.unloaded)
    }

    private func notifyLoadState(_ state: AIModelLoadState) async {
        if let loadStateCallback {
            await loadStateCallback(state)
        }
    }
}
