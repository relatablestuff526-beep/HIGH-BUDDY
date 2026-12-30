import Foundation
import WidgetKit

/// Dependency injection container owning all core services cleanly.
@MainActor
public final class AppContainer: ObservableObject {
    public let store: PersistenceStore
    public let router: AppRouter
    public let companionState: CompanionStateController
    public let providerRegistry: AIProviderRegistry
    public let conversationEngine: ConversationEngine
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
        let providerRegistry = AIProviderRegistry()
        let conversationEngine = ConversationEngine(providerRegistry: providerRegistry)
        let conversationViewModel = ConversationViewModel(
            store: store,
            engine: conversationEngine,
            companionState: companionState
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
        self.providerRegistry = providerRegistry
        self.conversationEngine = conversationEngine
        self.conversationViewModel = conversationViewModel
        self.speechRecognition = speechRecognition
        self.speechSynthesis = speechSynthesis
        self.voiceViewModel = voiceViewModel
        self.ambientEngine = ambientEngine
        self.sessionManager = sessionManager
        self.biometricAuth = biometricAuth

        syncSharedWidgetData()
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
