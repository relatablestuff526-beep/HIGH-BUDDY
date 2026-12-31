import XCTest
@testable import HighBuddy

@MainActor
final class PersistenceIntegrationTests: XCTestCase {
    func testConversationCRUDAndSearch() {
        let store = PersistenceStore(inMemory: true)
        let thread = store.createConversation(title: "New Hangout")
        XCTAssertEqual(store.conversations.count, 1)

        let userMsg = ChatMessage(role: .user, content: "Tell me about bioluminescent oceans", source: .user)
        store.appendMessage(userMsg, toConversationID: thread.id)

        XCTAssertEqual(store.conversations.first?.messages.count, 1)
        XCTAssertNotEqual(store.conversations.first?.title, "New Hangout", "First user message should auto-title default thread")

        let found = store.searchConversations(query: "bioluminescent")
        XCTAssertEqual(found.count, 1)
        XCTAssertTrue(store.searchConversations(query: "nonexistent_xyz").isEmpty)

        store.renameConversation(conversationID: thread.id, title: "Ocean Wonder")
        XCTAssertEqual(store.conversations.first?.title, "Ocean Wonder")

        store.deleteConversation(id: thread.id)
        XCTAssertTrue(store.conversations.isEmpty)
    }

    func testSessionLifecycleAndFavoritesPersistence() {
        let store = PersistenceStore(inMemory: true)
        let manager = SessionManager(store: store)

        manager.startSession(mood: .creative, hydrationReminder: false)
        XCTAssertNotNil(manager.activeSession)
        manager.updateActiveSession(mood: .calm, notes: "Listened to rain ambience.")
        manager.endActiveSession()
        XCTAssertNil(manager.activeSession)
        XCTAssertEqual(store.sessions.count, 1)
        XCTAssertEqual(store.sessions.first?.notes, "Listened to rain ambience.")

        let fav = FavoriteItem(id: "fav-1", kind: .fact, title: "Venus day > year", subtitle: "Space")
        store.toggleFavorite(fav)
        XCTAssertTrue(store.isFavorite(id: "fav-1"))
        store.toggleFavorite(fav)
        XCTAssertFalse(store.isFavorite(id: "fav-1"))
    }

    func testBulkWipeClearsAllUserData() {
        let store = PersistenceStore(inMemory: true)
        let thread = store.createConversation()
        store.appendMessage(ChatMessage(role: .user, content: "Private note", source: .user), toConversationID: thread.id)
        store.toggleFavorite(FavoriteItem(id: "f1", kind: .question, title: "Q", subtitle: "S"))
        store.saveSession(CompanionSession(moodCheckIn: .calm, notes: "Hi"))

        store.wipeAllLocalData()
        XCTAssertTrue(store.conversations.isEmpty)
        XCTAssertTrue(store.sessions.isEmpty)
        XCTAssertTrue(store.favorites.isEmpty)
        XCTAssertTrue(store.recentActivities.isEmpty)
    }

    func testInMemoryStoresIsolateSettingsAcrossInstances() {
        let storeA = PersistenceStore(inMemory: true)
        storeA.settings.hasCompletedOnboarding = true
        storeA.settings.companionName = "Nebula"

        let storeB = PersistenceStore(inMemory: true)
        XCTAssertFalse(storeB.settings.hasCompletedOnboarding)
        XCTAssertEqual(storeB.settings.companionName, "Buddy")
    }
}
