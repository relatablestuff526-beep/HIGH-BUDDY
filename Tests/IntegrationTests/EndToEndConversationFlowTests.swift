import XCTest
@testable import HighBuddy

@MainActor
final class EndToEndConversationFlowTests: XCTestCase {
    func testMultiTurnConversationRegenerationAndSupportiveFlow() async {
        let store = PersistenceStore(inMemory: true)
        let companion = CompanionStateController()
        let vm = ConversationViewModel(store: store, engine: ConversationEngine(), companionState: companion)

        vm.startNewConversation()
        await vm.sendMessage("Hey Buddy!")
        XCTAssertEqual(vm.activeConversation?.messages.count, 2)
        XCTAssertEqual(vm.activeConversation?.messages.last?.role, .assistant)

        // Regenerate assistant message
        if let assistantMsg = vm.activeConversation?.messages.last {
            await vm.regenerateMessage(assistantMsg)
            XCTAssertEqual(vm.activeConversation?.messages.count, 2)
        }

        // Supportive comfort mode flow
        await vm.sendMessage("I had a rough day and want to unwind", isComfortMode: true)
        XCTAssertEqual(vm.activeConversation?.messages.last?.source, .supportiveEngine)
        XCTAssertEqual(companion.currentMood, .supportive)

        // Entertainment flow
        await vm.sendMessage("Tell me a weird fact")
        XCTAssertEqual(vm.activeConversation?.messages.last?.source, .entertainmentEngine)
    }
}
