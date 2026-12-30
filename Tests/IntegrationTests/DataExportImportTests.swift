import XCTest
@testable import HighBuddy

@MainActor
final class DataExportImportTests: XCTestCase {
    func testExportAndImportRoundTrip() throws {
        let sourceStore = PersistenceStore(inMemory: true)
        let thread = sourceStore.createConversation(title: "Late Night Space Chat")
        sourceStore.appendMessage(ChatMessage(role: .user, content: "Tell me about Titan", source: .user), toConversationID: thread.id, updateTitleIfDefault: false)
        sourceStore.appendMessage(ChatMessage(role: .assistant, content: "Titan has methane lakes!", source: .onDeviceNLP), toConversationID: thread.id, updateTitleIfDefault: false)
        sourceStore.saveSession(CompanionSession(endedAt: Date(), moodCheckIn: .reflective, notes: "Great stargazing"))
        sourceStore.toggleFavorite(FavoriteItem(id: "fav-titan", kind: .fact, title: "Titan Rain", subtitle: "Space"))

        let jsonData = try DataExportService.exportJSON(from: sourceStore)
        XCTAssertFalse(jsonData.isEmpty)

        let targetStore = PersistenceStore(inMemory: true)
        let imported = try DataExportService.importJSON(jsonData, into: targetStore)

        XCTAssertEqual(imported.conversations.count, 1)
        XCTAssertEqual(targetStore.conversations.count, 1)
        XCTAssertEqual(targetStore.conversations.first?.title, "Late Night Space Chat")
        XCTAssertEqual(targetStore.conversations.first?.messages.count, 2)
        XCTAssertEqual(targetStore.sessions.count, 1)
        XCTAssertEqual(targetStore.favorites.count, 1)
    }

    func testImportRejectsCorruptedData() {
        let store = PersistenceStore(inMemory: true)
        let garbage = Data("not valid json {{{".utf8)
        XCTAssertThrowsError(try DataExportService.importJSON(garbage, into: store))
    }

    func testImportRejectsUnsupportedSchemaVersion() {
        let store = PersistenceStore(inMemory: true)
        let futureJSON = Data("""
        {"schemaVersion":99,"exportedAt":"2026-12-30T00:00:00Z","conversations":[],"sessions":[],"favorites":[]}
        """.utf8)
        XCTAssertThrowsError(try DataExportService.importJSON(futureJSON, into: store))
    }
}
