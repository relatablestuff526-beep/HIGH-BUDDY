import Foundation

/// Central HIGH BUDDY 2.0 conversation engine.
/// Pipeline:
/// 1. Input sanitization
/// 2. Minimal EmergencySafetyGuard (explicit immediate medical/self-harm/impaired-driving danger only)
/// 3. Token-budgeted context + rolling summary + relevance-scored 3-layer memory assembly (AIContextManager)
/// 4. Primary Local Open-Weight LLM (llama.cpp + Metal) with personality-tuned sampling parameters
/// 5. Optional secondary providers (Apple Foundation / LiteRT-LM) when configured
/// 6. Graceful offline NLP / Entertainment / Supportive fallback if no GGUF model is loaded (e.g., Simulator or before download)
public final class AIConversationEngine: Sendable {
    public let providerRegistry: AIProviderRegistry
    public let contextManager: AIContextManager
    public let emergencyGuard: EmergencySafetyGuard
    public let entertainmentEngine: EntertainmentContentEngine
    public let supportiveEngine: SupportiveConversationEngine
    public let deterministicEngine: DeterministicConversationEngine

    public init(
        providerRegistry: AIProviderRegistry = AIProviderRegistry(),
        contextManager: AIContextManager = AIContextManager(),
        emergencyGuard: EmergencySafetyGuard = EmergencySafetyGuard(),
        entertainmentEngine: EntertainmentContentEngine = EntertainmentContentEngine(),
        supportiveEngine: SupportiveConversationEngine = SupportiveConversationEngine(),
        deterministicEngine: DeterministicConversationEngine = DeterministicConversationEngine()
    ) {
        self.providerRegistry = providerRegistry
        self.contextManager = contextManager
        self.emergencyGuard = emergencyGuard
        self.entertainmentEngine = entertainmentEngine
        self.supportiveEngine = supportiveEngine
        self.deterministicEngine = deterministicEngine
    }

    public struct EngineReply: Sendable {
        public let message: ChatMessage
        public let suggestedMood: CompanionMood
        public let emergencyResult: EmergencySafetyResult
        public let metrics: AIGenerationMetrics?
    }

    public func respond(
        to rawInput: String,
        history: [ChatMessage],
        personality: CompanionPersonality,
        companionName: String,
        relevantMemories: [MemoryItem] = [],
        inferenceConfig: AIInferenceConfiguration = .default,
        providerPreference: AIProviderPreference = .llamaCppPrimary,
        isComfortMode: Bool = false,
        summarizeOlderTurns: Bool = true,
        onPartialUpdate: (@Sendable (String, ResponseSource) async -> Void)? = nil
    ) async -> EngineReply {
        let sanitized = TextSanitizer.sanitizeUserInput(rawInput)
        guard !sanitized.isEmpty else {
            let prompt = ChatMessage(
                role: .assistant,
                content: "Whenever you're ready — say what's on your mind, or ask for a weird fact, story, or quick game.",
                source: .deterministicLocal,
                personalityID: personality.id
            )
            return EngineReply(message: prompt, suggestedMood: .relaxed, emergencyResult: .clear, metrics: nil)
        }

        // 1. MINIMAL EMERGENCY SAFETY LAYER (independent of personality; never censors normal chats or jokes)
        let emergency = emergencyGuard.evaluate(sanitized)
        if emergency.level != .none, let emergencyText = emergency.responseText {
            let msg = ChatMessage(
                role: .assistant,
                content: emergencyText,
                source: .emergencySafety,
                personalityID: personality.id
            )
            return EngineReply(message: msg, suggestedMood: .supportive, emergencyResult: emergency, metrics: nil)
        }

        // 2. ASSEMBLE FULL CONVERSATIONAL CONTEXT + RELEVANT MEMORIES
        let tunedConfig = AIInferenceConfiguration.forPersonality(personality, base: inferenceConfig)
        let assembled = contextManager.assemble(
            userMessage: sanitized,
            history: history,
            personality: personality,
            companionName: companionName,
            relevantMemories: relevantMemories,
            contextLength: tunedConfig.contextLength,
            maxResponseTokens: tunedConfig.maxTokens,
            isComfortMode: isComfortMode,
            summarizeOlderTurns: summarizeOlderTurns
        )

        let requestContext = AIRequestContext(
            userMessage: sanitized,
            systemPrompt: assembled.systemPrompt,
            formattedMessages: assembled.messages,
            recentHistory: history,
            personality: personality,
            companionName: companionName,
            inferenceConfig: tunedConfig,
            isComfortMode: isComfortMode
        )

        // 3. TRY NEURAL LLM PROVIDERS FIRST (llama.cpp primary -> optional Apple Foundation / LiteRT)
        let ordered = providerRegistry.orderedProviders(preference: providerPreference)
        for provider in ordered where provider.responseSource.isGeneratedByLanguageModel && provider.availability.isAvailable {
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
                return EngineReply(
                    message: msg,
                    suggestedMood: result.suggestedMood,
                    emergencyResult: .clear,
                    metrics: result.metrics
                )
            } catch {
                if Task.isCancelled {
                    break
                }
                continue
            }
        }

        // 4. GRACEFUL OFFLINE FALLBACKS (when no local neural LLM is loaded — e.g. Simulator or uninstalled model)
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
            return EngineReply(message: msg, suggestedMood: supportive.suggestedMood, emergencyResult: .clear, metrics: nil)
        }

        if let entertainment = entertainmentEngine.matchEntertainmentIntent(for: sanitized, personality: personality) {
            let msg = ChatMessage(
                role: .assistant,
                content: entertainment.text,
                source: entertainment.source,
                personalityID: personality.id
            )
            return EngineReply(message: msg, suggestedMood: entertainment.suggestedMood, emergencyResult: .clear, metrics: nil)
        }

        // On-Device NaturalLanguage NLP fallback
        if let nlpResult = try? await providerRegistry.nlpFallbackProvider.generateReply(context: requestContext, onPartialToken: { partial in
            await onPartialUpdate?(partial, .onDeviceNLP)
        }) {
            let msg = ChatMessage(
                role: .assistant,
                content: nlpResult.text,
                source: nlpResult.source,
                personalityID: personality.id
            )
            return EngineReply(message: msg, suggestedMood: nlpResult.suggestedMood, emergencyResult: .clear, metrics: nil)
        }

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
        return EngineReply(message: msg, suggestedMood: fallback.suggestedMood, emergencyResult: .clear, metrics: nil)
    }

    public func cancelActiveGeneration() async {
        await providerRegistry.cancelAllActiveGenerations()
    }
}
