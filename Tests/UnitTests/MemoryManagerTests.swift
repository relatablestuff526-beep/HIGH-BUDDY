import XCTest
@testable import HighBuddy

@MainActor
final class MemoryManagerTests: XCTestCase {
    func testSensitivePersonalInfoIsBlockedFromMemoryStorage() {
        XCTAssertTrue(MemoryManager.containsSensitivePersonalData("My password is SuperSecret123!"))
        XCTAssertTrue(MemoryManager.containsSensitivePersonalData("My SSN is 123-45-6789"))
        XCTAssertTrue(MemoryManager.containsSensitivePersonalData("Card number 4111222233334444"))
        XCTAssertTrue(MemoryManager.containsSensitivePersonalData("My OpenAI api key is sk-123456"))
        XCTAssertFalse(MemoryManager.containsSensitivePersonalData("I really love stargazing and jazz music"))
    }

    func testThreeLayerMemoryApprovalDuplicatePreventionAndRelevanceRetrieval() {
        let store = PersistenceStore(inMemory: true)
        let manager = MemoryManager(container: store.container)

        // Session memory
        manager.addSessionMemory(content: "Currently brainstorming sci-fi short story ideas", category: .interests)
        XCTAssertEqual(manager.sessionMemories.count, 1)

        // Persistent user-approved memories
        XCTAssertTrue(manager.addPersistentMemory(content: "Prefers dark roast pour-over coffee in the morning", category: .preferences))
        XCTAssertTrue(manager.addPersistentMemory(content: "Plays acoustic guitar and writes indie folk songs", category: .interests))

        // Duplicate prevention
        XCTAssertFalse(manager.addPersistentMemory(content: "Prefers dark roast pour-over coffee in the morning", category: .preferences))
        XCTAssertEqual(manager.persistentMemories.count, 2)

        // Sensitive data rejection
        XCTAssertFalse(manager.addPersistentMemory(content: "My bank account password is 998877", category: .context))
        XCTAssertEqual(manager.persistentMemories.count, 2)

        // Relevance-based retrieval should prefer coffee memory for coffee question, not guitar memory
        let coffeeHits = manager.retrieveRelevantMemories(for: "Any tips for brewing pour-over coffee?", maxPersistent: 2)
        XCTAssertFalse(coffeeHits.isEmpty)
        XCTAssertTrue(coffeeHits.first?.content.contains("coffee") == true)

        // Search, edit, delete
        let guitarSearch = manager.searchMemories(query: "guitar")
        XCTAssertEqual(guitarSearch.count, 1)
        if let first = guitarSearch.first {
            manager.updatePersistentMemory(id: first.id, newContent: "Plays nylon-string classical guitar", category: .interests)
            XCTAssertEqual(manager.searchMemories(query: "classical").count, 1)
            manager.deletePersistentMemory(id: first.id)
            XCTAssertEqual(manager.persistentMemories.count, 1)
        }
    }

    func testSuggestionRequiresExplicitUserApprovalBeforePersisting() {
        let store = PersistenceStore(inMemory: true)
        let manager = MemoryManager(container: store.container)

        manager.extractMemorySuggestionIfAppropriate(from: "Remember that I love hiking in the Pacific Northwest")
        XCTAssertEqual(manager.pendingSuggestions.count, 1)
        XCTAssertEqual(manager.persistentMemories.count, 0, "Must never silently save persistent memory without user approval")

        if let suggestion = manager.pendingSuggestions.first {
            manager.approveSuggestion(suggestion)
        }
        XCTAssertEqual(manager.pendingSuggestions.count, 0)
        XCTAssertEqual(manager.persistentMemories.count, 1)
    }
}
