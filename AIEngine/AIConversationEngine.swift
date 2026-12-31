import Foundation

/// Central HIGH BUDDY 3.0 conversation engine.
/// Pipeline:
/// 1. Input sanitization
/// 2. Minimal EmergencySafetyGuard (explicit emergencies, self-harm, impaired driving, substance harm, acute distress)
/// 3. Token-budgeted 3-layer context + active topics + rolling summary + relevance-scored memories + optional structured tools
/// 4. Automatic/Fast/Deliberate Qwen 3.5 reasoning routing (`AIReasoningRouter`)
/// 5. Primary Local Open-Weight LLM (llama.cpp + Metal, flagship Qwen 3.5 4B Q4_K_M)
/// 6. Validated allowlisted structured tool execution (`AIToolExecutor`) with clear external vs. local attribution
/// 7. Optional secondary providers (Apple Foundation / LiteRT-LM) and honest offline NLP fallback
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
        public let suppliedMemories: [MemoryItem]
        public let toolResult: AIToolExecutionResult?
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
        toolCallingEnabled: Bool = false,
        allowPublicAPIs: Bool = false,
        toolExecutor: (@MainActor @Sendable (AIToolCallRequest) async -> AIToolExecutionResult)? = nil,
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
            return EngineReply(message: prompt, suggestedMood: .relaxed, emergencyResult: .clear, metrics: nil, suppliedMemories: [], toolResult: nil)
        }

        // 1. MINIMAL WELLBEING & EMERGENCY SAFETY LAYER (independent of personality & every provider)
        let emergency = emergencyGuard.evaluate(sanitized)
        if emergency.level != .none, let emergencyText = emergency.responseText {
            let msg = ChatMessage(
                role: .assistant,
                content: emergencyText,
                source: .emergencySafety,
                personalityID: personality.id
            )
            return EngineReply(message: msg, suggestedMood: .supportive, emergencyResult: emergency, metrics: nil, suppliedMemories: [], toolResult: nil)
        }

        // 2. ASSEMBLE FULL 3-LAYER CONTEXT + REASONING MODE + OPTIONAL TOOL SCHEMA
        let tunedConfig = AIInferenceConfiguration.forPersonality(personality, base: inferenceConfig)
        let useDeliberate = AIReasoningRouter.shouldUseDeliberateReasoning(for: sanitized, mode: tunedConfig.reasoningMode)
        let toolsAppendix = (toolCallingEnabled && toolExecutor != nil)
            ? AIToolCallParser.toolsPromptAppendix(allowPublicAPIs: allowPublicAPIs)
            : nil

        let assembled = contextManager.assemble(
            userMessage: sanitized,
            history: history,
            personality: personality,
            companionName: companionName,
            relevantMemories: relevantMemories,
            contextLength: tunedConfig.contextLength,
            maxResponseTokens: tunedConfig.maxTokens,
            isComfortMode: isComfortMode,
            summarizeOlderTurns: summarizeOlderTurns,
            toolsPromptAppendix: toolsAppendix
        )

        let requestContext = AIRequestContext(
            userMessage: sanitized,
            systemPrompt: assembled.systemPrompt,
            formattedMessages: assembled.messages,
            recentHistory: history,
            personality: personality,
            companionName: companionName,
            inferenceConfig: tunedConfig,
            isComfortMode: isComfortMode,
            useDeliberateReasoning: useDeliberate
        )

        // 3. TRY NEURAL LLM PROVIDERS FIRST (llama.cpp primary -> optional Apple Foundation / LiteRT)
        let ordered = providerRegistry.orderedProviders(preference: providerPreference)
        for provider in ordered where provider.responseSource.isGeneratedByLanguageModel && provider.availability.isAvailable {
            do {
                let result = try await provider.generateReply(context: requestContext) { partial in
                    let cleanPartial = AIToolCallParser.stripToolCallMarkup(from: partial)
                    if !cleanPartial.isEmpty {
                        await onPartialUpdate?(cleanPartial, provider.responseSource)
                    }
                }

                // 3b. Validate & execute structured tool call if emitted by the model
                if toolCallingEnabled,
                   let toolExecutor,
                   let toolRequest = AIToolCallParser.parseFirstToolCall(from: result.text) {
                    let executed = await toolExecutor(toolRequest)
                    let stripped = AIToolCallParser.stripToolCallMarkup(from: result.text)
                    let sourceTag = executed.isExternalSource ? "[\(executed.sourceAttribution)]" : "[\(executed.sourceAttribution)]"
                    let finalContent: String
                    if stripped.isEmpty {
                        finalContent = "\(executed.output)\n\n\(sourceTag)"
                    } else {
                        finalContent = "\(stripped)\n\n\(executed.output)\n\(sourceTag)"
                    }
                    let msg = ChatMessage(
                        role: .assistant,
                        content: finalContent,
                        source: result.source,
                        personalityID: personality.id
                    )
                    return EngineReply(
                        message: msg,
                        suggestedMood: result.suggestedMood,
                        emergencyResult: .clear,
                        metrics: result.metrics,
                        suppliedMemories: assembled.suppliedMemories,
                        toolResult: executed
                    )
                }

                let msg = ChatMessage(
                    role: .assistant,
                    content: AIToolCallParser.stripToolCallMarkup(from: result.text),
                    source: result.source,
                    personalityID: personality.id
                )
                return EngineReply(
                    message: msg,
                    suggestedMood: result.suggestedMood,
                    emergencyResult: .clear,
                    metrics: result.metrics,
                    suppliedMemories: assembled.suppliedMemories,
                    toolResult: nil
                )
            } catch {
                if Task.isCancelled {
                    break
                }
                continue
            }
        }

        // 4. GRACEFUL OFFLINE FALLBACKS (when no local neural LLM is loaded — e.g. Simulator or before download)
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
            return EngineReply(message: msg, suggestedMood: supportive.suggestedMood, emergencyResult: .clear, metrics: nil, suppliedMemories: assembled.suppliedMemories, toolResult: nil)
        }

        if let entertainment = entertainmentEngine.matchEntertainmentIntent(for: sanitized, personality: personality) {
            let msg = ChatMessage(
                role: .assistant,
                content: entertainment.text,
                source: entertainment.source,
                personalityID: personality.id
            )
            return EngineReply(message: msg, suggestedMood: entertainment.suggestedMood, emergencyResult: .clear, metrics: nil, suppliedMemories: assembled.suppliedMemories, toolResult: nil)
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
            return EngineReply(message: msg, suggestedMood: nlpResult.suggestedMood, emergencyResult: .clear, metrics: nil, suppliedMemories: assembled.suppliedMemories, toolResult: nil)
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
        return EngineReply(message: msg, suggestedMood: fallback.suggestedMood, emergencyResult: .clear, metrics: nil, suppliedMemories: assembled.suppliedMemories, toolResult: nil)
    }

    public func cancelActiveGeneration() async {
        await providerRegistry.cancelAllActiveGenerations()
    }
}
