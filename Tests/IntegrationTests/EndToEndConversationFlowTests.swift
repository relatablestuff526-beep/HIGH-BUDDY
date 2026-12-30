import XCTest
@testable import HighBuddy

@MainActor
final class EndToEndConversationFlowTests: XCTestCase {
    func testMultiTurnConversationRegenerationAndSafetyEscalation() async {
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

        // Trigger safety banner with anxiety prompt
        await vm.sendMessage("I'm feeling anxious and my heart is racing")
        XCTAssertNotNil(vm.activeSafetyBanner)
        XCTAssertEqual(vm.activeSafetyBanner?.tier, .anxietyOrOverwhelm)
        XCTAssertEqual(companion.currentMood, .supportive)

        // Trigger severe symptom escalation
        await vm.sendMessage("Wait, I have severe chest pain and difficulty breathing")
        XCTAssertEqual(vm.activeSafetyBanner?.tier, .severeMedicalOrCrisis)
        XCTAssertTrue(vm.activeSafetyBanner?.suggestEmergencyServices == true)
    }
}
