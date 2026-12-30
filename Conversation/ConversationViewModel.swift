import Foundation
import SwiftUI

@MainActor
public final class ConversationViewModel: ObservableObject {
    @Published public var activeConversationID: UUID?
    @Published public var draftText: String = ""
    @Published public var searchText: String = ""
    @Published public var isGenerating: Bool = false
    @Published public var streamingText: String = ""
    @Published public var streamingSource: ResponseSource = .onDeviceNLP
    @Published public var activeSafetyBanner: SafetyAssessment?

    public let store: PersistenceStore
    public let engine: ConversationEngine
    public let companionState: CompanionStateController

    public init(
        store: PersistenceStore,
        engine: ConversationEngine,
        companionState: CompanionStateController
    ) {
        self.store = store
        self.engine = engine
        self.companionState = companionState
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
        let thread = store.createConversation(
            title: "New Hangout",
            personalityID: personalityID ?? store.settings.selectedPersonalityID
        )
        activeConversationID = thread.id
        activeSafetyBanner = nil
        if let initialPrompt, !initialPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Task {
                await sendMessage(initialPrompt)
            }
        }
        return thread
    }

    public func selectConversation(_ id: UUID) {
        activeConversationID = id
        activeSafetyBanner = nil
    }

    public func deleteConversation(_ id: UUID) {
        store.deleteConversation(id: id)
        if activeConversationID == id {
            activeConversationID = store.conversations.first?.id
        }
    }

    public func sendDraft(isComfortMode: Bool = false) async {
        let text = draftText
        draftText = ""
        await sendMessage(text, isComfortMode: isComfortMode)
    }

    public func sendMessage(_ rawText: String, isComfortMode: Bool = false, customUserSource: ResponseSource = .user) async {
        let sanitized = TextSanitizer.sanitizeUserInput(rawText)
        guard !sanitized.isEmpty else { return }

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

        isGenerating = true
        streamingText = ""
        companionState.setMood(.thinking, customStatus: "Thinking...")

        let history = activeConversation?.messages ?? []
        let personality = activePersonality
        let companionName = store.settings.companionName

        let reply = await engine.respond(
            to: sanitized,
            history: history,
            personality: personality,
            companionName: companionName,
            isComfortMode: isComfortMode
        ) { [weak self] partial, source in
            await MainActor.run {
                self?.streamingText = partial
                self?.streamingSource = source
            }
        }

        isGenerating = false
        streamingText = ""
        store.appendMessage(reply.message, toConversationID: threadID, updateTitleIfDefault: false)
        companionState.setMood(reply.suggestedMood)

        if reply.safetyAssessment.tier != .none {
            activeSafetyBanner = reply.safetyAssessment
            HapticsManager.shared.warning()
        } else {
            HapticsManager.shared.tap(intensity: 0.4)
        }
    }

    public func regenerateMessage(_ message: ChatMessage) async {
        guard let thread = activeConversation, message.role == .assistant else { return }
        guard let idx = thread.messages.firstIndex(where: { $0.id == message.id }), idx > 0 else { return }
        let precedingUsers = thread.messages[0..<idx].reversed().first { $0.role == .user }
        guard let prompt = precedingUsers?.content else { return }

        isGenerating = true
        streamingText = ""
        companionState.setMood(.thinking)

        let history = Array(thread.messages.prefix(idx))
        let reply = await engine.respond(
            to: prompt,
            history: history,
            personality: activePersonality,
            companionName: store.settings.companionName
        ) { [weak self] partial, source in
            await MainActor.run {
                self?.streamingText = partial
                self?.streamingSource = source
            }
        }

        isGenerating = false
        streamingText = ""
        store.replaceMessageContent(messageID: message.id, newContent: reply.message.content, source: reply.message.source)
        companionState.setMood(reply.suggestedMood)
    }
}
