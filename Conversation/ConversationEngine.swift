import Foundation

/// Central modular conversation orchestrator combining:
/// 1. SafetyClassifier (always first — never delayed or overridden)
/// 2. SupportiveConversationEngine (when Comfort Mode or Supportive Buddy detects emotional need)
/// 3. EntertainmentContentEngine (offline jokes, facts, riddles, WYR, stories)
/// 4. AIProviderRegistry (Apple Foundation Models when supported -> Apple NaturalLanguage On-Device NLP -> Deterministic Local fallback)
public final class ConversationEngine: Sendable {
    public let safetyClassifier: SafetyClassifier
    public let providerRegistry: AIProviderRegistry
    public let entertainmentEngine: EntertainmentContentEngine
    public let supportiveEngine: SupportiveConversationEngine
    public let deterministicEngine: DeterministicConversationEngine

    public init(
        safetyClassifier: SafetyClassifier = SafetyClassifier(),
        providerRegistry: AIProviderRegistry = AIProviderRegistry(),
        entertainmentEngine: EntertainmentContentEngine = EntertainmentContentEngine(),
        supportiveEngine: SupportiveConversationEngine = SupportiveConversationEngine(),
        deterministicEngine: DeterministicConversationEngine = DeterministicConversationEngine()
    ) {
        self.safetyClassifier = safetyClassifier
        self.providerRegistry = providerRegistry
        self.entertainmentEngine = entertainmentEngine
        self.supportiveEngine = supportiveEngine
        self.deterministicEngine = deterministicEngine
    }

    public struct EngineReply: Sendable {
        public let message: ChatMessage
        public let suggestedMood: CompanionMood
        public let safetyAssessment: SafetyAssessment
    }

    public func respond(
        to rawInput: String,
        history: [ChatMessage],
        personality: CompanionPersonality,
        companionName: String,
        isComfortMode: Bool = false,
        onPartialUpdate: (@Sendable (String, ResponseSource) async -> Void)? = nil
    ) async -> EngineReply {
        let sanitized = TextSanitizer.sanitizeUserInput(rawInput)
        guard !sanitized.isEmpty else {
            let prompt = ChatMessage(
                role: .assistant,
                content: "Take your time — type or say whatever's on your mind, or ask me for a weird fact or a fun question!",
                source: .deterministicLocal,
                personalityID: personality.id
            )
            return EngineReply(message: prompt, suggestedMood: .relaxed, safetyAssessment: .safe)
        }

        // 1. SAFETY ALWAYS RUNS FIRST
        let safety = safetyClassifier.assess(sanitized)
        if safety.tier != .none, let safetyText = safety.responseMessage {
            let msg = ChatMessage(
                role: .assistant,
                content: safetyText,
                source: .safetySystem,
                personalityID: personality.id,
                safetyTier: safety.tier
            )
            return EngineReply(message: msg, suggestedMood: .supportive, safetyAssessment: safety)
        }

        // 2. COMFORT MODE OR EXPLICIT EMOTIONAL SUPPORT ROUTING
        let lower = sanitized.lowercased()
        let emotionalSignals = ["lonely", "alone", "sad", "rough day", "bad day", "upset", "tired", "insomnia", "grounding", "breathing"]
        if isComfortMode || personality.id == BuiltInPersonality.supportiveBuddy.rawValue && emotionalSignals.contains(where: { lower.contains($0) }) || emotionalSignals.contains(where: { lower.contains($0) }) {
            let supportive = supportiveEngine.generateSupportiveReply(for: sanitized, companionName: companionName, isComfortMode: isComfortMode)
            let msg = ChatMessage(
                role: .assistant,
                content: supportive.text,
                source: supportive.source,
                personalityID: personality.id
            )
            return EngineReply(message: msg, suggestedMood: supportive.suggestedMood, safetyAssessment: .safe)
        }

        // 3. LOCAL ENTERTAINMENT ENGINE (explicit requests for jokes/facts/riddles/WYR/questions/stories)
        if let entertainment = entertainmentEngine.matchEntertainmentIntent(for: sanitized, personality: personality) {
            let msg = ChatMessage(
                role: .assistant,
                content: entertainment.text,
                source: entertainment.source,
                personalityID: personality.id
            )
            return EngineReply(message: msg, suggestedMood: entertainment.suggestedMood, safetyAssessment: .safe)
        }

        // 4. MODULAR ON-DEVICE AI PROVIDERS (Foundation Models -> NaturalLanguage NLP -> Deterministic Fallback)
        let requestContext = AIRequestContext(
            userMessage: sanitized,
            recentHistory: history,
            personality: personality,
            companionName: companionName,
            isComfortMode: isComfortMode
        )

        for provider in providerRegistry.providers where provider.availability.isAvailable {
            do {
                let result = try await provider.generateReply(context: requestContext) { partial in
                    await onPartialUpdate?(partial, provider.responseSource)
                }
                let msg = ChatMessage(
                    role: .assistant,
                    content: result.text,
                    source: result.source,
                    personalityID: personality.id
                )
                return EngineReply(message: msg, suggestedMood: result.suggestedMood, safetyAssessment: .safe)
            } catch {
                continue
            }
        }

        // Final deterministic fallback (always succeeds offline)
        let fallback = deterministicEngine.craftContextualReply(
            context: requestContext,
            sentiment: 0,
            keywords: sanitized.lowercased().split(separator: " ").map(String.init).filter { $0.count > 3 },
            entities: [],
            isQuestion: sanitized.hasSuffix("?"),
            sourceOverride: .deterministicLocal
        )
        let msg = ChatMessage(
            role: .assistant,
            content: fallback.text,
            source: fallback.source,
            personalityID: personality.id
        )
        return EngineReply(message: msg, suggestedMood: fallback.suggestedMood, safetyAssessment: .safe)
    }
}
