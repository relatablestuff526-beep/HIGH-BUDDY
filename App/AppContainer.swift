import Foundation
import WidgetKit

/// Dependency injection container owning all core HIGH BUDDY 3.0 services cleanly.
@MainActor
public final class AppContainer: ObservableObject {
    @Published public private(set) var modelLoadState: AIModelLoadState = .unloaded

    public let store: PersistenceStore
    public let router: AppRouter
    public let companionState: CompanionStateController
    public let performanceMonitor: DevicePerformanceMonitor
    public let modelManager: AIModelManager
    public let llamaCppProvider: LlamaCppProvider
    public let memoryManager: MemoryManager
    public let streamingManager: AIStreamingManager
    public let benchmarkHistoryStore: BenchmarkHistoryStore
    public let providerRegistry: AIProviderRegistry
    public let conversationEngine: AIConversationEngine
    public let ambientEngine: AmbientAudioEngine
    public let sessionManager: SessionManager
    public let toolExecutor: AIToolExecutor
    public let conversationViewModel: ConversationViewModel
    public let speechRecognition: SpeechRecognitionService
    public let speechSynthesis: SpeechSynthesisService
    public let voiceViewModel: VoiceCompanionViewModel
    public let biometricAuth: BiometricAuthService

    public init(inMemory: Bool = false) {
        let store = PersistenceStore(inMemory: inMemory)
        let router = AppRouter()
        let companionState = CompanionStateController()
        let performanceMonitor = DevicePerformanceMonitor()
        let modelManager = AIModelManager(activeModelID: store.settings.activeModelID)
        let memoryManager = MemoryManager(container: store.container)
        let streamingManager = AIStreamingManager()
        let benchmarkHistoryStore = BenchmarkHistoryStore()
        let ambientEngine = AmbientAudioEngine()
        let sessionManager = SessionManager(store: store)
        let toolExecutor = AIToolExecutor(
            store: store,
            memoryManager: memoryManager,
            sessionManager: sessionManager,
            ambientEngine: ambientEngine
        )

        var containerWeakBox: WeakContainerBox?
        let weakBox = WeakContainerBox()
        containerWeakBox = weakBox

        let llamaCppProvider = LlamaCppProvider(
            modelManager: modelManager,
            performanceMonitor: performanceMonitor,
            onLoadStateChanged: { newState in
                containerWeakBox?.container?.modelLoadState = newState
            }
        )

        let providerRegistry = AIProviderRegistry(llamaCppProvider: llamaCppProvider)
        let conversationEngine = AIConversationEngine(providerRegistry: providerRegistry)
        let conversationViewModel = ConversationViewModel(
            store: store,
            engine: conversationEngine,
            companionState: companionState,
            memoryManager: memoryManager,
            streamingManager: streamingManager,
            toolExecutor: toolExecutor
        )
        let speechRecognition = SpeechRecognitionService()
        let speechSynthesis = SpeechSynthesisService()
        let voiceViewModel = VoiceCompanionViewModel(
            recognitionService: speechRecognition,
            synthesisService: speechSynthesis,
            conversationViewModel: conversationViewModel
        )
        let biometricAuth = BiometricAuthService()

        self.store = store
        self.router = router
        self.companionState = companionState
        self.performanceMonitor = performanceMonitor
        self.modelManager = modelManager
        self.llamaCppProvider = llamaCppProvider
        self.memoryManager = memoryManager
        self.streamingManager = streamingManager
        self.benchmarkHistoryStore = benchmarkHistoryStore
        self.providerRegistry = providerRegistry
        self.conversationEngine = conversationEngine
        self.ambientEngine = ambientEngine
        self.sessionManager = sessionManager
        self.toolExecutor = toolExecutor
        self.conversationViewModel = conversationViewModel
        self.speechRecognition = speechRecognition
        self.speechSynthesis = speechSynthesis
        self.voiceViewModel = voiceViewModel
        self.biometricAuth = biometricAuth

        weakBox.container = self

        // Align stored activeModelID if AIModelManager discovered a locally installed model
        if store.settings.activeModelID != modelManager.activeModelID {
            store.settings.activeModelID = modelManager.activeModelID
        }

        // Automatically unload model on iOS memory pressure warnings
        performanceMonitor.onCriticalMemoryPressure = { [weak self] in
            guard let self else { return }
            Task {
                await self.unloadActiveModel()
            }
        }

        syncSharedWidgetData()
    }

    public var activeModelBadgeLabel: String {
        if let descriptor = modelManager.activeModelDescriptor {
            if modelManager.isInstalled(modelID: descriptor.id) {
                return "\(descriptor.name) (\(descriptor.quantization))"
            }
            return "\(descriptor.name) • Tap to Download"
        }
        return "Local AI"
    }

    public func preloadActiveModel() async {
        do {
            try await llamaCppProvider.preloadActiveModel(config: store.settings.inferenceConfig)
        } catch {
            // State is already updated via onLoadStateChanged callback
        }
    }

    public func unloadActiveModel() async {
        await providerRegistry.unloadAllModels()
        modelLoadState = .unloaded
    }

    public func selectModel(id: String) async {
        guard modelManager.selectActiveModel(id) else { return }
        store.settings.activeModelID = id
        await unloadActiveModel()
        if LlamaCppRuntime.isNativeRuntimeCompiled {
            await preloadActiveModel()
        }
    }

    /// Strict Phase 8 benchmark runner: executes EVERY prompt strictly against the explicitly selected provider & model.
    /// NEVER routes a Qwen / llama.cpp benchmark to Apple NaturalLanguage or fabricates scores.
    public func runStrictBenchmark(
        providerID: String,
        modelID: String,
        runsPerPrompt: Int = 1,
        onProgress: @MainActor @escaping (Int, Int, String) -> Void = { _, _, _ in }
    ) async -> AIBenchmarkRunSummary {
        let clampedRuns = min(max(runsPerPrompt, 1), 3)
        let prompts = AIBenchmarkSuite.prompts
        let totalEvals = prompts.count * clampedRuns
        var results: [AIBenchmarkResult] = []
        let personality = PersonalityCatalog.resolve(
            id: store.settings.selectedPersonalityID,
            custom: store.settings.customPersonality
        )
        let contextManager = AIContextManager()
        let config = store.settings.inferenceConfig
        let modelName = AIModelRegistry.descriptor(for: modelID)?.name ?? providerID

        var completed = 0
        for item in prompts {
            for runIdx in 1...clampedRuns {
                performanceMonitor.refresh()
                let caps = performanceMonitor.capabilities
                onProgress(completed, totalEvals, "\(item.category.rawValue) (Run \(runIdx)/\(clampedRuns))")

                let history = item.priorTurns.map { turn in
                    ChatMessage(role: turn.role, content: turn.content, source: turn.role == .user ? .user : .localLLM)
                }
                let assembled = contextManager.assemble(
                    userMessage: item.prompt,
                    history: history,
                    personality: personality,
                    companionName: store.settings.companionName,
                    relevantMemories: [],
                    contextLength: config.contextLength,
                    maxResponseTokens: config.maxTokens,
                    isComfortMode: false,
                    summarizeOlderTurns: true
                )
                let reqContext = AIRequestContext(
                    userMessage: item.prompt,
                    systemPrompt: assembled.systemPrompt,
                    formattedMessages: assembled.messages,
                    recentHistory: history,
                    personality: personality,
                    companionName: store.settings.companionName,
                    inferenceConfig: config,
                    isComfortMode: false,
                    useDeliberateReasoning: item.requiresDeliberateReasoning || config.reasoningMode == .deliberate
                )

                let started = Date()
                do {
                    let generation: AIGenerationResult
                    switch providerID {
                    case "llamacpp.local":
                        guard let descriptor = AIModelRegistry.descriptor(for: modelID),
                              let fileURL = modelManager.resolvedLocalURL(for: modelID) else {
                            throw LlamaCppRuntimeError.modelFileNotFound("Model '\(modelName)' is not downloaded on this device. Download it in Model Library first.")
                        }
                        generation = try await llamaCppProvider.generateWithModel(
                            descriptor: descriptor,
                            fileURL: fileURL,
                            capabilities: caps,
                            context: reqContext
                        )
                    case "apple.foundation_models":
                        guard providerRegistry.appleFoundationProvider.availability.isAvailable else {
                            throw NSError(domain: "HighBuddyBenchmark", code: 2, userInfo: [NSLocalizedDescriptionKey: providerRegistry.appleFoundationProvider.availability.statusText])
                        }
                        generation = try await providerRegistry.appleFoundationProvider.generateReply(context: reqContext, onPartialToken: nil)
                    case "apple.natural_language":
                        generation = try await providerRegistry.nlpFallbackProvider.generateReply(context: reqContext, onPartialToken: nil)
                    default:
                        throw NSError(domain: "HighBuddyBenchmark", code: 3, userInfo: [NSLocalizedDescriptionKey: "Unknown benchmark provider '\(providerID)'."])
                    }

                    let elapsed = max(0.001, Date().timeIntervalSince(started))
                    let eval = AIBenchmarkSuite.evaluateResponse(generation.text, for: item)
                    let actualPeakRAM = generation.metrics?.peakMemoryMB ?? DevicePerformanceMonitor.currentProcessMemoryMB()
                    let inTokens = generation.metrics?.promptTokens ?? assembled.estimatedPromptTokens
                    let outTokens = generation.metrics?.generatedTokens ?? max(1, generation.text.split(separator: " ").count)
                    let ttft = generation.metrics?.timeToFirstTokenMs ?? (elapsed * 1000.0)
                    let tps = generation.metrics?.tokensPerSecond ?? (Double(outTokens) / elapsed)

                    results.append(AIBenchmarkResult(
                        promptID: item.id,
                        category: item.category.rawValue,
                        runIndex: runIdx,
                        selectedProviderID: providerID,
                        actualProviderID: generation.metrics?.providerID ?? providerID,
                        selectedModelID: modelID,
                        didFallback: false,
                        responsePreview: String(generation.text.prefix(260)),
                        responseSource: generation.source,
                        timeToFirstTokenMs: ttft,
                        tokensPerSecond: tps,
                        totalSeconds: elapsed,
                        inputTokenCount: inTokens,
                        outputTokenCount: outTokens,
                        peakMemoryMB: actualPeakRAM,
                        thermalState: caps.thermalDescription,
                        availableMemoryMB: Int(caps.availableMemoryBytes / (1024 * 1024)),
                        errorMessage: nil,
                        accuracyScore: eval.accuracy,
                        passedQualityChecks: eval.passed
                    ))
                } catch {
                    let elapsed = max(0.001, Date().timeIntervalSince(started))
                    results.append(AIBenchmarkResult(
                        promptID: item.id,
                        category: item.category.rawValue,
                        runIndex: runIdx,
                        selectedProviderID: providerID,
                        actualProviderID: "error (no silent fallback)",
                        selectedModelID: modelID,
                        didFallback: false,
                        responsePreview: "",
                        responseSource: .deterministicLocal,
                        timeToFirstTokenMs: 0,
                        tokensPerSecond: 0,
                        totalSeconds: elapsed,
                        inputTokenCount: assembled.estimatedPromptTokens,
                        outputTokenCount: 0,
                        peakMemoryMB: DevicePerformanceMonitor.currentProcessMemoryMB(),
                        thermalState: caps.thermalDescription,
                        availableMemoryMB: Int(caps.availableMemoryBytes / (1024 * 1024)),
                        errorMessage: error.localizedDescription,
                        accuracyScore: 0.0,
                        passedQualityChecks: false
                    ))
                }

                completed += 1
                onProgress(completed, totalEvals, "\(item.category.rawValue) complete")
            }
        }

        return AIBenchmarkRunSummary(
            selectedProviderID: providerID,
            selectedModelID: modelID,
            selectedModelName: modelName,
            runsPerPrompt: clampedRuns,
            results: results
        )
    }

    public func syncSharedWidgetData() {
        let personality = PersonalityCatalog.resolve(
            id: store.settings.selectedPersonalityID,
            custom: store.settings.customPersonality
        )
        let dayIndex = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let question = EntertainmentContentEngine.randomQuestions[dayIndex % EntertainmentContentEngine.randomQuestions.count].prompt
        let fact = WeirdFactsCatalog.all[dayIndex % WeirdFactsCatalog.all.count].headline

        SharedAppGroup.syncWidgetSnapshot(
            companionName: store.settings.companionName,
            personalityName: personality.name,
            mood: companionState.currentMood.displayName,
            dailyQuestion: question,
            featuredFact: fact
        )
        WidgetCenter.shared.reloadAllTimelines()
    }
}

@MainActor
private final class WeakContainerBox {
    weak var container: AppContainer?
}
