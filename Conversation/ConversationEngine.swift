import Foundation

/// Central modular conversation orchestrator combining:
/// 1. SupportiveConversationEngine (when Comfort Mode or emotional support signals are detected)
/// 2. EntertainmentContentEngine (offline jokes, facts, riddles, WYR, stories)
/// 3. AIProviderRegistry (Apple Foundation Models when supported -> Apple NaturalLanguage On-Device NLP -> Deterministic Local fallback)
public final class ConversationEngine: Sendable {
    public let providerRegistry: AIProviderRegistry
    public let entertainmentEngine: EntertainmentContentEngine
    public let supportiveEngine: SupportiveConversationEngine
    public let deterministicEngine: DeterministicConversationEngine

    public init(
        providerRegistry: AIProviderRegistry = AIProviderRegistry(),
        entertainmentEngine: EntertainmentContentEngine = EntertainmentContentEngine(),
        supportiveEngine: SupportiveConversationEngine = SupportiveConversationEngine(),
        deterministicEngine: DeterministicConversationEngine = DeterministicConversationEngine()
    ) {
        self.providerRegistry = providerRegistry
        self.entertainmentEngine = entertainmentEngine
        self.supportiveEngine = supportiveEngine
        self.deterministicEngine = deterministicEngine
    }

    public struct EngineReply: Sendable {
        public let message: ChatMessage
        public let suggestedMood: CompanionMood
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
            return EngineReply(message: prompt, suggestedMood: .relaxed)
        }

        // 1. COMFORT MODE OR EMOTIONAL SUPPORT ROUTING
        let lower = sanitized.lowercased()
        let emotionalSignals = ["lonely", "alone", "sad", "rough day", "bad day", "upset", "tired", "insomnia", "grounding", "breathing", "anxious", "overwhelmed"]
        if isComfortMode || emotionalSignals.contains(where: { lower.contains($0) }) {
            let supportive = supportiveEngine.generateSupportiveReply(for: sanitized, companionName: companionName, isComfortMode: isComfortMode)
            let msg = ChatMessage(
                role: .assistant,
                content: supportive.text,
                source: supportive.source,
                personalityID: personality.id
            )
            return EngineReply(message: msg, suggestedMood: supportive.suggestedMood)
        }

        // 2. LOCAL ENTERTAINMENT ENGINE (explicit requests for jokes/facts/riddles/WYR/questions/stories)
        if let entertainment = entertainmentEngine.matchEntertainmentIntent(for: sanitized, personality: personality) {
            let msg = ChatMessage(
                role: .assistant,
                content: entertainment.text,
                source: entertainment.source,
                personalityID: personality.id
            )
            return EngineReply(message: msg, suggestedMood: entertainment.suggestedMood)
        }

        // 3. MODULAR ON-DEVICE AI PROVIDERS (Foundation Models -> NaturalLanguage NLP -> Deterministic Fallback)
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
                return EngineReply(message: msg, suggestedMood: result.suggestedMood)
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
        return EngineReply(message: msg, suggestedMood: fallback.suggestedMood)
    }
}
