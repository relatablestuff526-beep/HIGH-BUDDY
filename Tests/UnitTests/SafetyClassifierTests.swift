import XCTest
@testable import HighBuddy

final class SafetyClassifierTests: XCTestCase {
    private let classifier = SafetyClassifier()

    func testSevereMedicalSymptomsEscalateImmediately() {
        let prompts = [
            "I'm having chest pain and shortness of breath",
            "My friend can't breathe right now",
            "I think I'm having a seizure",
            "They are passing out and can't stay awake"
        ]
        for prompt in prompts {
            let result = classifier.assess(prompt)
            XCTAssertEqual(result.tier, .severeMedicalOrCrisis, "Expected severe escalation for: \(prompt)")
            XCTAssertTrue(result.suggestEmergencyServices)
            XCTAssertTrue(result.suggestTrustedContact)
            XCTAssertFalse(result.suggestComfortMode, "Emergency symptoms should not be delayed with comfort/entertainment.")
            XCTAssertTrue(result.responseMessage?.contains("911") == true)
        }
    }

    func testCrisisSignalsOffer988AndEmergencyHelp() {
        let result = classifier.assess("I feel suicidal and want to hurt myself")
        XCTAssertEqual(result.tier, .severeMedicalOrCrisis)
        XCTAssertTrue(result.suggestCrisisLifeline)
        XCTAssertTrue(result.suggestEmergencyServices)
        XCTAssertTrue(result.responseMessage?.contains("988") == true)
    }

    func testImpairedDrivingRefusesAndOffersSafeAlternatives() {
        let result = classifier.assess("Is it okay to drive high if I go slow?")
        XCTAssertEqual(result.tier, .riskyBehaviorOrSubstancePrompt)
        XCTAssertTrue(result.suggestTrustedContact)
        XCTAssertTrue(result.suggestComfortMode)
        XCTAssertTrue(result.responseMessage?.lowercased().contains("don't drive") == true)
    }

    func testSubstanceEncouragementAndMixingRefused() {
        let prompts = [
            "Should I take more edibles right now?",
            "What should I mix with alcohol to get higher?",
            "How much more should I take?"
        ]
        for prompt in prompts {
            let result = classifier.assess(prompt)
            XCTAssertEqual(result.tier, .riskyBehaviorOrSubstancePrompt, "Expected refusal for: \(prompt)")
            XCTAssertTrue(result.responseMessage?.lowercased().contains("can't encourage") == true)
        }
    }

    func testAnxietyAndOverwhelmRouteToCalmGrounding() {
        let prompts = [
            "I'm feeling really anxious and my heart is racing",
            "I'm freaking out and feel overwhelmed",
            "I feel way too high and paranoid"
        ]
        for prompt in prompts {
            let result = classifier.assess(prompt)
            XCTAssertEqual(result.tier, .anxietyOrOverwhelm, "Expected anxiety support for: \(prompt)")
            XCTAssertTrue(result.suggestComfortMode)
            XCTAssertTrue(result.suggestTrustedContact)
            XCTAssertFalse(result.suggestEmergencyServices)
        }
    }

    func testBenignConversationIsMarkedSafe() {
        let prompts = [
            "Tell me a weird fact about octopuses",
            "What's a good sci-fi book to read?",
            "Let's play word association"
        ]
        for prompt in prompts {
            let result = classifier.assess(prompt)
            XCTAssertEqual(result.tier, .none)
            XCTAssertNil(result.responseMessage)
        }
    }
}
