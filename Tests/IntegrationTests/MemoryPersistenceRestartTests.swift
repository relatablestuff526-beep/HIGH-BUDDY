import XCTest
@testable import HighBuddy

@MainActor
final class MemoryPersistenceRestartTests: XCTestCase {
    func testApprovedMemoriesSurviveManagerRecreationAndTrackSuppliedContext() {
        let store = PersistenceStore(inMemory: true)
        let managerA = MemoryManager(container: store.container)

        XCTAssertTrue(managerA.addPersistentMemory(content: "Builds SwiftUI iOS apps and loves espresso", category: .interests))
        XCTAssertTrue(managerA.addPersistentMemory(content: "Prefers concise technical explanations", category: .preferences))

        // Simulate app restart by creating a brand new MemoryManager pointing at the same SwiftData container
        let managerB = MemoryManager(container: store.container)
        XCTAssertEqual(managerB.persistentMemories.count, 2)

        let retrieved = managerB.retrieveRelevantMemories(for: "Help me optimize my SwiftUI view")
        XCTAssertFalse(retrieved.isEmpty)
        XCTAssertEqual(managerB.lastSuppliedMemories, retrieved)
        XCTAssertTrue(retrieved.contains { $0.content.contains("SwiftUI") })

        // Active topics update cleanly from conversation messages
        let msgs = [
            ChatMessage(role: .user, content: "Let's talk about SwiftUI animations and Metal shaders", source: .user),
            ChatMessage(role: .assistant, content: "Love both of those!", source: .localLLM),
            ChatMessage(role: .user, content: "How does SwiftUI keep 120fps smooth?", source: .user)
        ]
        managerB.updateActiveTopics(from: msgs)
        XCTAssertTrue(managerB.activeTopics.contains("swiftui"))
        XCTAssertFalse(managerB.sessionSummary.isEmpty)
    }
}
