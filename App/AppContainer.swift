import Foundation
import WidgetKit

/// Dependency injection container owning all core HIGH BUDDY 2.0 services cleanly.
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
    public let providerRegistry: AIProviderRegistry
    public let conversationEngine: AIConversationEngine
    public let conversationViewModel: ConversationViewModel
    public let speechRecognition: SpeechRecognitionService
    public let speechSynthesis: SpeechSynthesisService
    public let voiceViewModel: VoiceCompanionViewModel
    public let ambientEngine: AmbientAudioEngine
    public let sessionManager: SessionManager
    public let biometricAuth: BiometricAuthService

    public init(inMemory: Bool = false) {
        let store = PersistenceStore(inMemory: inMemory)
        let router = AppRouter()
        let companionState = CompanionStateController()
        let performanceMonitor = DevicePerformanceMonitor()
        let modelManager = AIModelManager(activeModelID: store.settings.activeModelID)
        let memoryManager = MemoryManager(container: store.container)
        let streamingManager = AIStreamingManager()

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
            streamingManager: streamingManager
        )
        let speechRecognition = SpeechRecognitionService()
        let speechSynthesis = SpeechSynthesisService()
        let voiceViewModel = VoiceCompanionViewModel(
            recognitionService: speechRecognition,
            synthesisService: speechSynthesis,
            conversationViewModel: conversationViewModel
        )
        let ambientEngine = AmbientAudioEngine()
        let sessionManager = SessionManager(store: store)
        let biometricAuth = BiometricAuthService()

        self.store = store
        self.router = router
        self.companionState = companionState
        self.performanceMonitor = performanceMonitor
        self.modelManager = modelManager
        self.llamaCppProvider = llamaCppProvider
        self.memoryManager = memoryManager
        self.streamingManager = streamingManager
        self.providerRegistry = providerRegistry
        self.conversationEngine = conversationEngine
        self.conversationViewModel = conversationViewModel
        self.speechRecognition = speechRecognition
        self.speechSynthesis = speechSynthesis
        self.voiceViewModel = voiceViewModel
        self.ambientEngine = ambientEngine
        self.sessionManager = sessionManager
        self.biometricAuth = biometricAuth

        weakBox.container = self

        // Align stored activeModelID if AIModelManager discovered a bundled/installed model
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
        guard modelManager.selectActiveModel(id: id) else { return }
        store.settings.activeModelID = id
        await unloadActiveModel()
        if LlamaCppRuntime.isNativeRuntimeCompiled {
            await preloadActiveModel()
        }
    }

    public func runBenchmarkSuite() async -> [AIBenchmarkResult] {
        var results: [AIBenchmarkResult] = []
        let personality = PersonalityCatalog.resolve(
            id: store.settings.selectedPersonalityID,
            custom: store.settings.customPersonality
        )
        let modelID = modelManager.activeModelID
        let providerPref = store.settings.providerPreference
        let config = store.settings.inferenceConfig

        for item in AIBenchmarkSuite.prompts {
            performanceMonitor.refresh()
            let caps = performanceMonitor.capabilities
            let started = Date()
            let reply = await conversationEngine.respond(
                to: item.prompt,
                history: [],
                personality: personality,
                companionName: store.settings.companionName,
                relevantMemories: [],
                inferenceConfig: config,
                providerPreference: providerPref,
                isComfortMode: false,
                summarizeOlderTurns: false
            )
            let elapsed = max(0.01, Date().timeIntervalSince(started))
            let ttft = reply.metrics?.timeToFirstTokenMs ?? (elapsed * 1000.0)
            let tps = reply.metrics?.tokensPerSecond ?? (Double(max(1, reply.message.content.split(separator: " ").count)) / elapsed)
            let preview = String(reply.message.content.prefix(240))
            let passed = AIBenchmarkSuite.evaluateResponseQuality(reply.message.content)

            results.append(AIBenchmarkResult(
                promptID: item.id,
                category: item.category,
                providerID: reply.metrics?.providerID ?? reply.message.source.rawValue,
                modelID: reply.metrics?.modelID ?? modelID,
                responsePreview: preview,
                responseSource: reply.message.source,
                timeToFirstTokenMs: ttft,
                tokensPerSecond: tps,
                totalSeconds: elapsed,
                thermalState: caps.thermalDescription,
                availableMemoryMB: Int(caps.availableMemoryBytes / (1024 * 1024)),
                passedQualityChecks: passed
            ))
        }
        return results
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
