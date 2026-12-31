import Foundation
import SwiftData
import Combine

public struct RecentActivityItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let category: String
    public let sfSymbol: String
    public let timestamp: Date

    public init(id: UUID = UUID(), title: String, category: String, sfSymbol: String, timestamp: Date = Date()) {
        self.id = id
        self.title = title
        self.category = category
        self.sfSymbol = sfSymbol
        self.timestamp = timestamp
    }
}

/// Central local-first persistence coordinator backed by SwiftData + Keychain + UserDefaults.
@MainActor
public final class PersistenceStore: ObservableObject {
    public let container: ModelContainer
    private let settingsKey = "com.highbuddy.app.settings.v1"
    private let defaults: UserDefaults
    private let keychain: KeychainStore

    @Published public var settings: AppSettings {
        didSet {
            saveSettings()
        }
    }

    @Published public private(set) var conversations: [ConversationThread] = []
    @Published public private(set) var sessions: [CompanionSession] = []
    @Published public private(set) var favorites: [FavoriteItem] = []
    @Published public private(set) var recentActivities: [RecentActivityItem] = []

    public init(inMemory: Bool = false, defaults: UserDefaults? = nil, keychain: KeychainStore = KeychainStore()) {
        if let defaults {
            self.defaults = defaults
        } else if inMemory {
            let suiteName = "com.highbuddy.inmemory.\(UUID().uuidString)"
            let ephemeral = UserDefaults(suiteName: suiteName) ?? .standard
            ephemeral.removePersistentDomain(forName: suiteName)
            self.defaults = ephemeral
        } else {
            self.defaults = .standard
        }
        self.keychain = keychain

        let schema = Schema([
            ConversationEntity.self,
            MessageEntity.self,
            SessionEntity.self,
            FavoriteItemEntity.self,
            ActivityRecordEntity.self,
            MemoryItemEntity.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        do {
            self.container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            let fallbackConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            self.container = try! ModelContainer(for: schema, configurations: [fallbackConfig])
        }

        self.settings = Self.loadSettings(from: self.defaults, key: settingsKey, keychain: keychain)
        HapticsManager.shared.isEnabled = self.settings.hapticsEnabled
        refreshAll()
    }

    private var context: ModelContext {
        container.mainContext
    }

    // MARK: - Settings

    private static func loadSettings(from defaults: UserDefaults, key: String, keychain: KeychainStore) -> AppSettings {
        var loaded = AppSettings()
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
            loaded = decoded
        }
        if let contactData = keychain.load(account: "trusted_contact"),
           let contact = try? JSONDecoder().decode(TrustedContact.self, from: contactData) {
            loaded.trustedContact = contact
        }
        return loaded
    }

    private func saveSettings() {
        HapticsManager.shared.isEnabled = settings.hapticsEnabled
        if let contactData = try? JSONEncoder().encode(settings.trustedContact) {
            keychain.save(contactData, account: "trusted_contact")
        }
        var sanitizedSettings = settings
        sanitizedSettings.trustedContact = TrustedContact(
            name: settings.trustedContact.name,
            phoneNumber: "",
            relationship: settings.trustedContact.relationship
        )
        if let encoded = try? JSONEncoder().encode(sanitizedSettings) {
            defaults.set(encoded, forKey: settingsKey)
        }
    }

    // MARK: - Refresh

    public func refreshAll() {
        refreshConversations()
        refreshSessions()
        refreshFavorites()
        refreshRecentActivities()
    }

    public func refreshConversations() {
        let descriptor = FetchDescriptor<ConversationEntity>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let entities = (try? context.fetch(descriptor)) ?? []
        conversations = entities.map { $0.toDomain() }
    }

    public func refreshSessions() {
        let descriptor = FetchDescriptor<SessionEntity>(
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        let entities = (try? context.fetch(descriptor)) ?? []
        sessions = entities.map { $0.toDomain() }
    }

    public func refreshFavorites() {
        let descriptor = FetchDescriptor<FavoriteItemEntity>(
            sortBy: [SortDescriptor(\.savedAt, order: .reverse)]
        )
        let entities = (try? context.fetch(descriptor)) ?? []
        favorites = entities.map { $0.toDomain() }
    }

    public func refreshRecentActivities() {
        let descriptor = FetchDescriptor<ActivityRecordEntity>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        let entities = (try? context.fetch(descriptor)) ?? []
        recentActivities = entities.prefix(10).map {
            RecentActivityItem(id: $0.id, title: $0.title, category: $0.category, sfSymbol: $0.sfSymbol, timestamp: $0.timestamp)
        }
    }

    // MARK: - Conversations CRUD

    @discardableResult
    public func createConversation(title: String = "New Hangout", personalityID: String? = nil) -> ConversationThread {
        let entity = ConversationEntity(
            title: title,
            personalityID: personalityID ?? settings.selectedPersonalityID
        )
        context.insert(entity)
        try? context.save()
        refreshConversations()
        return entity.toDomain()
    }

    public func appendMessage(_ message: ChatMessage, toConversationID conversationID: UUID, updateTitleIfDefault: Bool = true) {
        let predicate = #Predicate<ConversationEntity> { $0.id == conversationID }
        var descriptor = FetchDescriptor<ConversationEntity>(predicate: predicate)
        descriptor.fetchLimit = 1

        guard let conversation = (try? context.fetch(descriptor))?.first else { return }

        let msgEntity = MessageEntity(
            id: message.id,
            roleRaw: message.role.rawValue,
            content: message.content,
            timestamp: message.timestamp,
            sourceRaw: message.source.rawValue,
            personalityID: message.personalityID,
            conversation: conversation
        )
        conversation.messages.append(msgEntity)
        conversation.updatedAt = message.timestamp
        if updateTitleIfDefault && message.role == .user && conversation.title == "New Hangout" {
            conversation.title = TextSanitizer.deriveThreadTitle(from: message.content)
        }
        try? context.save()
        refreshConversations()
    }

    public func replaceMessageContent(messageID: UUID, newContent: String, source: ResponseSource) {
        let predicate = #Predicate<MessageEntity> { $0.id == messageID }
        var descriptor = FetchDescriptor<MessageEntity>(predicate: predicate)
        descriptor.fetchLimit = 1
        guard let entity = (try? context.fetch(descriptor))?.first else { return }
        entity.content = newContent
        entity.sourceRaw = source.rawValue
        entity.conversation?.updatedAt = Date()
        try? context.save()
        refreshConversations()
    }

    public func updateConversationPersonality(conversationID: UUID, personalityID: String) {
        let predicate = #Predicate<ConversationEntity> { $0.id == conversationID }
        var descriptor = FetchDescriptor<ConversationEntity>(predicate: predicate)
        descriptor.fetchLimit = 1
        guard let entity = (try? context.fetch(descriptor))?.first else { return }
        entity.personalityID = personalityID
        try? context.save()
        refreshConversations()
    }

    public func renameConversation(conversationID: UUID, title: String) {
        let trimmed = TextSanitizer.sanitizeUserInput(title, maxLength: 80)
        guard !trimmed.isEmpty else { return }
        let predicate = #Predicate<ConversationEntity> { $0.id == conversationID }
        var descriptor = FetchDescriptor<ConversationEntity>(predicate: predicate)
        descriptor.fetchLimit = 1
        guard let entity = (try? context.fetch(descriptor))?.first else { return }
        entity.title = trimmed
        try? context.save()
        refreshConversations()
    }

    public func deleteConversation(id: UUID) {
        let predicate = #Predicate<ConversationEntity> { $0.id == id }
        if let entities = try? context.fetch(FetchDescriptor<ConversationEntity>(predicate: predicate)) {
            for entity in entities {
                context.delete(entity)
            }
            try? context.save()
            refreshConversations()
        }
    }

    public func deleteAllConversations() {
        let entities = (try? context.fetch(FetchDescriptor<ConversationEntity>())) ?? []
        for entity in entities {
            context.delete(entity)
        }
        try? context.save()
        refreshConversations()
    }

    public func searchConversations(query: String) -> [ConversationThread] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return conversations }
        return conversations.filter { thread in
            if thread.title.lowercased().contains(trimmed) { return true }
            return thread.messages.contains { $0.content.lowercased().contains(trimmed) }
        }
    }

    // MARK: - Sessions CRUD

    public func saveSession(_ session: CompanionSession) {
        let targetID = session.id
        let predicate = #Predicate<SessionEntity> { $0.id == targetID }
        var descriptor = FetchDescriptor<SessionEntity>(predicate: predicate)
        descriptor.fetchLimit = 1

        if let existing = (try? context.fetch(descriptor))?.first {
            existing.endedAt = session.endedAt
            existing.moodRaw = session.moodCheckIn.rawValue
            existing.notes = session.notes
            existing.hydrationReminderEnabled = session.hydrationReminderEnabled
            existing.summary = session.summary
        } else {
            let entity = SessionEntity(
                id: session.id,
                startedAt: session.startedAt,
                endedAt: session.endedAt,
                moodRaw: session.moodCheckIn.rawValue,
                notes: session.notes,
                hydrationReminderEnabled: session.hydrationReminderEnabled,
                summary: session.summary
            )
            context.insert(entity)
        }
        try? context.save()
        refreshSessions()
    }

    public func deleteSession(id: UUID) {
        let predicate = #Predicate<SessionEntity> { $0.id == id }
        if let entities = try? context.fetch(FetchDescriptor<SessionEntity>(predicate: predicate)) {
            for entity in entities {
                context.delete(entity)
            }
            try? context.save()
            refreshSessions()
        }
    }

    public func deleteAllSessions() {
        let entities = (try? context.fetch(FetchDescriptor<SessionEntity>())) ?? []
        for entity in entities {
            context.delete(entity)
        }
        try? context.save()
        refreshSessions()
    }

    // MARK: - Favorites CRUD

    public func isFavorite(id: String) -> Bool {
        favorites.contains { $0.id == id }
    }

    public func toggleFavorite(_ item: FavoriteItem) {
        let targetID = item.id
        let predicate = #Predicate<FavoriteItemEntity> { $0.id == targetID }
        if let existing = (try? context.fetch(FetchDescriptor<FavoriteItemEntity>(predicate: predicate)))?.first {
            context.delete(existing)
        } else {
            let entity = FavoriteItemEntity(
                id: item.id,
                kindRaw: item.kind.rawValue,
                title: item.title,
                subtitle: item.subtitle,
                savedAt: item.savedAt
            )
            context.insert(entity)
        }
        try? context.save()
        refreshFavorites()
    }

    // MARK: - Activity Log

    public func recordActivity(title: String, category: String, sfSymbol: String) {
        let record = ActivityRecordEntity(title: title, category: category, sfSymbol: sfSymbol)
        context.insert(record)
        try? context.save()
        refreshRecentActivities()
    }

    // MARK: - Bulk Wipe

    public func wipeAllLocalData() {
        deleteAllConversations()
        deleteAllSessions()
        let favs = (try? context.fetch(FetchDescriptor<FavoriteItemEntity>())) ?? []
        favs.forEach { context.delete($0) }
        let acts = (try? context.fetch(FetchDescriptor<ActivityRecordEntity>())) ?? []
        acts.forEach { context.delete($0) }
        let mems = (try? context.fetch(FetchDescriptor<MemoryItemEntity>())) ?? []
        mems.forEach { context.delete($0) }
        try? context.save()
        keychain.delete(account: "trusted_contact")
        defaults.removeObject(forKey: settingsKey)
        settings = AppSettings(hasCompletedOnboarding: true)
        refreshAll()
    }
}
