import Foundation
import SwiftData

@Model
public final class ConversationEntity {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var createdAt: Date
    public var updatedAt: Date
    public var personalityID: String
    @Relationship(deleteRule: .cascade, inverse: \MessageEntity.conversation)
    public var messages: [MessageEntity]

    public init(
        id: UUID = UUID(),
        title: String = "New Hangout",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        personalityID: String = BuiltInPersonality.buddy.rawValue,
        messages: [MessageEntity] = []
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.personalityID = personalityID
        self.messages = messages
    }

    public func toDomain() -> ConversationThread {
        let sortedMessages = messages
            .sorted { $0.timestamp < $1.timestamp }
            .map { $0.toDomain() }
        return ConversationThread(
            id: id,
            title: title,
            createdAt: createdAt,
            updatedAt: updatedAt,
            personalityID: personalityID,
            messages: sortedMessages
        )
    }
}

@Model
public final class MessageEntity {
    @Attribute(.unique) public var id: UUID
    public var roleRaw: String
    public var content: String
    public var timestamp: Date
    public var sourceRaw: String
    public var personalityID: String?
    public var safetyTierRaw: String
    public var conversation: ConversationEntity?

    public init(
        id: UUID = UUID(),
        roleRaw: String,
        content: String,
        timestamp: Date = Date(),
        sourceRaw: String,
        personalityID: String? = nil,
        safetyTierRaw: String = SafetySeverityTier.none.rawValue,
        conversation: ConversationEntity? = nil
    ) {
        self.id = id
        self.roleRaw = roleRaw
        self.content = content
        self.timestamp = timestamp
        self.sourceRaw = sourceRaw
        self.personalityID = personalityID
        self.safetyTierRaw = safetyTierRaw
        self.conversation = conversation
    }

    public func toDomain() -> ChatMessage {
        ChatMessage(
            id: id,
            role: MessageRole(rawValue: roleRaw) ?? .assistant,
            content: content,
            timestamp: timestamp,
            source: ResponseSource(rawValue: sourceRaw) ?? .deterministicLocal,
            personalityID: personalityID,
            safetyTier: SafetySeverityTier(rawValue: safetyTierRaw) ?? .none,
            isStreaming: false
        )
    }
}

@Model
public final class SessionEntity {
    @Attribute(.unique) public var id: UUID
    public var startedAt: Date
    public var endedAt: Date?
    public var moodRaw: String
    public var notes: String
    public var hydrationReminderEnabled: Bool
    public var summary: String

    public init(
        id: UUID = UUID(),
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        moodRaw: String = SessionMoodCheckIn.calm.rawValue,
        notes: String = "",
        hydrationReminderEnabled: Bool = false,
        summary: String = ""
    ) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.moodRaw = moodRaw
        self.notes = notes
        self.hydrationReminderEnabled = hydrationReminderEnabled
        self.summary = summary
    }

    public func toDomain() -> CompanionSession {
        CompanionSession(
            id: id,
            startedAt: startedAt,
            endedAt: endedAt,
            moodCheckIn: SessionMoodCheckIn(rawValue: moodRaw) ?? .calm,
            notes: notes,
            hydrationReminderEnabled: hydrationReminderEnabled,
            summary: summary
        )
    }
}

@Model
public final class FavoriteItemEntity {
    @Attribute(.unique) public var id: String
    public var kindRaw: String
    public var title: String
    public var subtitle: String
    public var savedAt: Date

    public init(id: String, kindRaw: String, title: String, subtitle: String, savedAt: Date = Date()) {
        self.id = id
        self.kindRaw = kindRaw
        self.title = title
        self.subtitle = subtitle
        self.savedAt = savedAt
    }

    public func toDomain() -> FavoriteItem {
        FavoriteItem(
            id: id,
            kind: FavoriteContentKind(rawValue: kindRaw) ?? .question,
            title: title,
            subtitle: subtitle,
            savedAt: savedAt
        )
    }
}

@Model
public final class ActivityRecordEntity {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var category: String
    public var sfSymbol: String
    public var timestamp: Date

    public init(id: UUID = UUID(), title: String, category: String, sfSymbol: String, timestamp: Date = Date()) {
        self.id = id
        self.title = title
        self.category = category
        self.sfSymbol = sfSymbol
        self.timestamp = timestamp
    }
}
