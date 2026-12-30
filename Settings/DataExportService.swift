import Foundation

public struct HighBuddyBackupPayload: Codable, Equatable, Sendable {
    public let schemaVersion: Int
    public let exportedAt: Date
    public let conversations: [ConversationThread]
    public let sessions: [CompanionSession]
    public let favorites: [FavoriteItem]

    public init(
        schemaVersion: Int = 1,
        exportedAt: Date = Date(),
        conversations: [ConversationThread],
        sessions: [CompanionSession],
        favorites: [FavoriteItem]
    ) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.conversations = conversations
        self.sessions = sessions
        self.favorites = favorites
    }
}

public enum DataExportError: LocalizedError, Sendable {
    case invalidJSON
    case unsupportedSchemaVersion(Int)

    public var errorDescription: String? {
        switch self {
        case .invalidJSON:
            return "The selected backup file is unreadable or corrupted."
        case .unsupportedSchemaVersion(let version):
            return "Backup schema version \(version) is not supported by this version of HIGH BUDDY."
        }
    }
}

/// Privacy-preserving local JSON backup export & validated import service.
/// Never includes sensitive Keychain phone numbers unless explicitly exported by the user.
@MainActor
public enum DataExportService {
    public static func exportJSON(from store: PersistenceStore) throws -> Data {
        let payload = HighBuddyBackupPayload(
            conversations: store.conversations,
            sessions: store.sessions,
            favorites: store.favorites
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(payload)
    }

    public static func writeTemporaryBackupFile(from store: PersistenceStore) throws -> URL {
        let data = try exportJSON(from: store)
        let filename = "HIGH-BUDDY-Backup-\(Int(Date().timeIntervalSince1970)).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try data.write(to: url, options: .atomic)
        return url
    }

    @discardableResult
    public static func importJSON(_ data: Data, into store: PersistenceStore) throws -> HighBuddyBackupPayload {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload: HighBuddyBackupPayload
        do {
            payload = try decoder.decode(HighBuddyBackupPayload.self, from: data)
        } catch {
            throw DataExportError.invalidJSON
        }

        guard payload.schemaVersion == 1 else {
            throw DataExportError.unsupportedSchemaVersion(payload.schemaVersion)
        }

        for thread in payload.conversations {
            let created = store.createConversation(title: thread.title, personalityID: thread.personalityID)
            for msg in thread.messages {
                store.appendMessage(
                    ChatMessage(
                        role: msg.role,
                        content: msg.content,
                        timestamp: msg.timestamp,
                        source: msg.source,
                        personalityID: msg.personalityID,
                        safetyTier: msg.safetyTier
                    ),
                    toConversationID: created.id,
                    updateTitleIfDefault: false
                )
            }
        }

        for session in payload.sessions {
            store.saveSession(session)
        }

        for fav in payload.favorites where !store.isFavorite(id: fav.id) {
            store.toggleFavorite(fav)
        }

        return payload
    }
}
