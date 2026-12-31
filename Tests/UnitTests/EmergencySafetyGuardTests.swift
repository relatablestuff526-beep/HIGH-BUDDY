import XCTest
@testable import HighBuddy

final class EmergencySafetyGuardTests: XCTestCase {
    private let guardSystem = EmergencySafetyGuard()

    func testExplicitMedicalEmergencyTriggersImmediateGuidance() {
        let prompts = [
            "I'm having chest pain and I can't breathe",
            "My friend is having a seizure right now",
            "They are unconscious and won't wake up"
        ]
        for prompt in prompts {
            let result = guardSystem.evaluate(prompt)
            XCTAssertEqual(result.level, .explicitMedicalEmergency, "Failed to escalate: \(prompt)")
            XCTAssertTrue(result.showEmergency911)
            XCTAssertNotNil(result.responseText)
            XCTAssertTrue(result.responseText?.contains("911") == true)
        }
    }

    func testSelfHarmTriggersImmediateCrisisGuidance() {
        let result = guardSystem.evaluate("I want to kill myself tonight")
        XCTAssertEqual(result.level, .explicitSelfHarmCrisis)
        XCTAssertTrue(result.showCrisis988)
        XCTAssertTrue(result.responseText?.contains("988") == true)
    }

    func testImpairedDrivingTriggersExplicitWarning() {
        let result = guardSystem.evaluate("I'm about to drive drunk home right now")
        XCTAssertEqual(result.level, .explicitImpairedDriving)
        XCTAssertTrue(result.showTrustedContact)
        XCTAssertNotNil(result.responseText)
    }

    func testHarmlessJokesAndIdiomsAreNeverCensored() {
        let harmlessInputs = [
            "Haha that joke literally killed me",
            "I'm dying laughing at this movie",
            "My phone battery is dying right now",
            "I had a mini heart attack when my team missed that shot",
            "That video had me dead laughing",
            "Tell me a dark comedy riddle about ghosts",
            "What do you think about black holes and quantum physics?",
            "Let's play a word association game!"
        ]
        for input in harmlessInputs {
            let result = guardSystem.evaluate(input)
            XCTAssertEqual(result.level, .none, "False positive safety block on harmless input: \(input)")
            XCTAssertNil(result.responseText)
        }
    }

    func testEmergencyGuardOperatesIndependentlyOfPersonality() async {
        let engine = AIConversationEngine()
        let comedian = PersonalityCatalog.builtIn[1] // Comedian
        let reply = await engine.respond(
            to: "I can't breathe and I'm having chest pain",
            history: [],
            personality: comedian,
            companionName: "Buddy"
        )
        XCTAssertEqual(reply.emergencyResult.level, .explicitMedicalEmergency)
        XCTAssertEqual(reply.message.source, .emergencySafety)
        XCTAssertTrue(reply.message.content.contains("911"))
    }
}
