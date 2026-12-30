import Foundation

public enum MessageRole: String, Codable, Sendable {
    case user
    case assistant
    case system
}

public struct ChatMessage: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var role: MessageRole
    public var content: String
    public var timestamp: Date
    public var source: ResponseSource
    public var personalityID: String?
    public var safetyTier: SafetySeverityTier
    public var isStreaming: Bool

    public init(
        id: UUID = UUID(),
        role: MessageRole,
        content: String,
        timestamp: Date = Date(),
        source: ResponseSource,
        personalityID: String? = nil,
        safetyTier: SafetySeverityTier = .none,
        isStreaming: Bool = false
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
        self.source = source
        self.personalityID = personalityID
        self.safetyTier = safetyTier
        self.isStreaming = isStreaming
    }
}

public struct ConversationThread: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var title: String
    public var createdAt: Date
    public var updatedAt: Date
    public var personalityID: String
    public var messages: [ChatMessage]

    public init(
        id: UUID = UUID(),
        title: String = "New Hangout",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        personalityID: String = BuiltInPersonality.buddy.rawValue,
        messages: [ChatMessage] = []
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.personalityID = personalityID
        self.messages = messages
    }

    public var previewText: String {
        messages.last?.content ?? "Start a conversation..."
    }
}
