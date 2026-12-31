import Foundation
import SwiftUI

@MainActor
public final class ConversationViewModel: ObservableObject {
    @Published public var activeConversationID: UUID?
    @Published public var draftText: String = ""
    @Published public var searchText: String = ""
    @Published public var isGenerating: Bool = false
    @Published public var streamingText: String = ""
    @Published public var streamingSource: ResponseSource = .localLLM
    @Published public var activeEmergencyBanner: EmergencySafetyResult?
    @Published public var lastGenerationMetrics: AIGenerationMetrics?
    @Published public var lastSuppliedMemories: [MemoryItem] = []
    @Published public var lastToolResult: AIToolExecutionResult?

    public let store: PersistenceStore
    public let engine: AIConversationEngine
    public let companionState: CompanionStateController
    public let memoryManager: MemoryManager
    public let streamingManager: AIStreamingManager
    public let toolExecutor: AIToolExecutor?

    public init(
        store: PersistenceStore,
        engine: AIConversationEngine,
        companionState: CompanionStateController,
        memoryManager: MemoryManager? = nil,
        streamingManager: AIStreamingManager? = nil,
        toolExecutor: AIToolExecutor? = nil
    ) {
        self.store = store
        self.engine = engine
        self.companionState = companionState
        self.memoryManager = memoryManager ?? MemoryManager(container: store.container)
        self.streamingManager = streamingManager ?? AIStreamingManager()
        self.toolExecutor = toolExecutor
        self.activeConversationID = store.conversations.first?.id
    }

    public var activeConversation: ConversationThread? {
        guard let id = activeConversationID else { return store.conversations.first }
        return store.conversations.first { $0.id == id }
    }

    public var filteredConversations: [ConversationThread] {
        store.searchConversations(query: searchText)
    }

    public var activePersonality: CompanionPersonality {
        let id = activeConversation?.personalityID ?? store.settings.selectedPersonalityID
        return PersonalityCatalog.resolve(id: id, custom: store.settings.customPersonality)
    }

    @discardableResult
    public func startNewConversation(initialPrompt: String? = nil, personalityID: String? = nil) -> ConversationThread {
        cancelGeneration()
        let thread = store.createConversation(
            title: "New Hangout",
            personalityID: personalityID ?? store.settings.selectedPersonalityID
        )
        activeConversationID = thread.id
        activeEmergencyBanner = nil
        if let initialPrompt, !initialPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Task {
                await sendMessage(initialPrompt)
            }
        }
        return thread
    }

    public func selectConversation(_ id: UUID) {
        cancelGeneration()
        activeConversationID = id
        activeEmergencyBanner = nil
    }

    public func deleteConversation(_ id: UUID) {
        store.deleteConversation(id: id)
        if activeConversationID == id {
            activeConversationID = store.conversations.first?.id
        }
    }

    public func cancelGeneration() {
        guard isGenerating || streamingManager.isStreaming else { return }
        streamingManager.cancel()
        isGenerating = false
        streamingText = ""
        companionState.setMood(.relaxed)
    }

    public func sendDraft(isComfortMode: Bool = false) async {
        let text = draftText
        draftText = ""
        await sendMessage(text, isComfortMode: isComfortMode)
    }

    public func sendMessage(
        _ rawText: String,
        isComfortMode: Bool = false,
        customUserSource: ResponseSource = .user,
        onStreamChunk: ((String) -> Void)? = nil
    ) async {
        let sanitized = TextSanitizer.sanitizeUserInput(rawText)
        guard !sanitized.isEmpty else { return }

        // Prevent duplicate or overlapping generation requests
        guard streamingManager.beginStream(source: .localLLM, cancelHandler: { [engine] in
            await engine.cancelActiveGeneration()
        }) else {
            return
        }

        let threadID: UUID
        if let currentID = activeConversation?.id {
            threadID = currentID
        } else {
            let created = store.createConversation(personalityID: store.settings.selectedPersonalityID)
            activeConversationID = created.id
            threadID = created.id
        }

        let userMsg = ChatMessage(
            role: .user,
            content: sanitized,
            source: customUserSource,
            personalityID: activePersonality.id
        )
        store.appendMessage(userMsg, toConversationID: threadID)
        store.recordActivity(title: "Chatted with \(store.settings.companionName)", category: "Chat", sfSymbol: "bubble.left.and.bubble.right.fill")

        let history = activeConversation?.messages ?? []
        if store.settings.memoryEnabled {
            memoryManager.extractMemorySuggestionIfAppropriate(from: sanitized)
            memoryManager.updateActiveTopics(from: history)
        }

        isGenerating = true
        streamingText = ""
        companionState.setMood(.thinking, customStatus: "Thinking...")

        let personality = activePersonality
        let companionName = store.settings.companionName
        let memories = store.settings.memoryEnabled
            ? memoryManager.retrieveRelevantMemories(for: sanitized)
            : []
        let config = store.settings.inferenceConfig
        let preference = store.settings.providerPreference
        let autoSummarize = store.settings.autoSummarizeLongChats
        let toolsEnabled = store.settings.toolCallingEnabled
        let allowPublic = store.settings.allowPublicAPIIntegrations
        let executorRef = self.toolExecutor

        let toolCallback: (@MainActor @Sendable (AIToolCallRequest) async -> AIToolExecutionResult)? = executorRef.map { exec in
            { req in
                await exec.execute(req)
            }
        }

        let reply = await engine.respond(
            to: sanitized,
            history: history,
            personality: personality,
            companionName: companionName,
            relevantMemories: memories,
            inferenceConfig: config,
            providerPreference: preference,
            isComfortMode: isComfortMode,
            summarizeOlderTurns: autoSummarize,
            toolCallingEnabled: toolsEnabled,
            allowPublicAPIs: allowPublic,
            toolExecutor: toolCallback
        ) { [weak self] partial, source in
            await MainActor.run { [weak self] in
                guard let self, self.isGenerating else { return }
                self.streamingText = partial
                self.streamingSource = source
                self.streamingManager.updatePartial(text: partial, source: source)
                onStreamChunk?(partial)
            }
        }

        isGenerating = false
        streamingText = ""
        streamingManager.finishStream(metrics: reply.metrics)
        lastGenerationMetrics = reply.metrics
        lastSuppliedMemories = reply.suppliedMemories
        lastToolResult = reply.toolResult

        store.appendMessage(reply.message, toConversationID: threadID, updateTitleIfDefault: false)
        companionState.setMood(reply.suggestedMood)

        if reply.emergencyResult.level != .none {
            activeEmergencyBanner = reply.emergencyResult
            HapticsManager.shared.warning()
        } else {
            activeEmergencyBanner = nil
            HapticsManager.shared.tap(intensity: 0.4)
        }
    }

    public func regenerateMessage(_ message: ChatMessage) async {
        guard let thread = activeConversation, message.role == .assistant else { return }
        guard let idx = thread.messages.firstIndex(where: { $0.id == message.id }), idx > 0 else { return }
        let precedingUsers = thread.messages[0..<idx].reversed().first { $0.role == .user }
        guard let prompt = precedingUsers?.content else { return }

        guard streamingManager.beginStream(source: .localLLM, cancelHandler: { [engine] in
            await engine.cancelActiveGeneration()
        }) else {
            return
        }

        isGenerating = true
        streamingText = ""
        companionState.setMood(.thinking)

        let history = Array(thread.messages.prefix(idx))
        let memories = store.settings.memoryEnabled ? memoryManager.retrieveRelevantMemories(for: prompt) : []

        let reply = await engine.respond(
            to: prompt,
            history: history,
            personality: activePersonality,
            companionName: store.settings.companionName,
            relevantMemories: memories,
            inferenceConfig: store.settings.inferenceConfig,
            providerPreference: store.settings.providerPreference,
            summarizeOlderTurns: store.settings.autoSummarizeLongChats
        ) { [weak self] partial, source in
            await MainActor.run { [weak self] in
                guard let self, self.isGenerating else { return }
                self.streamingText = partial
                self.streamingSource = source
                self.streamingManager.updatePartial(text: partial, source: source)
            }
        }

        isGenerating = false
        streamingText = ""
        streamingManager.finishStream(metrics: reply.metrics)
        lastGenerationMetrics = reply.metrics
        store.replaceMessageContent(messageID: message.id, newContent: reply.message.content, source: reply.message.source)
        companionState.setMood(reply.suggestedMood)
    }
}
