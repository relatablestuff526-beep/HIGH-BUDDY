import XCTest
@testable import HighBuddy

final class AIInferenceConfigAndBenchmarkTests: XCTestCase {
    func testInferenceConfigurationClampingPreventsDegenerateValues() {
        let extreme = AIInferenceConfiguration(
            temperature: 99.0,
            topP: 0.01,
            topK: 0,
            repetitionPenalty: 5.0,
            maxTokens: 99999,
            contextLength: 128,
            thinkingTokenBudget: 9999,
            timeoutSeconds: 9999
        )

        XCTAssertLessThanOrEqual(extreme.temperature, 1.35)
        XCTAssertGreaterThanOrEqual(extreme.topP, 0.10)
        XCTAssertGreaterThanOrEqual(extreme.topK, 1)
        XCTAssertLessThanOrEqual(extreme.repetitionPenalty, 1.45)
        XCTAssertLessThanOrEqual(extreme.maxTokens, 1536)
        XCTAssertGreaterThanOrEqual(extreme.contextLength, 1024)
        XCTAssertLessThanOrEqual(extreme.thinkingTokenBudget, 768)
        XCTAssertLessThanOrEqual(extreme.timeoutSeconds, 180.0)
    }

    func testPersonalityPresetsGenerateDistinctConfigsAndSystemPrompts() {
        let comedian = PersonalityCatalog.builtIn[1]
        let scienceNerd = PersonalityCatalog.builtIn[3]
        let chill = PersonalityCatalog.builtIn[4]

        let comedianCfg = AIInferenceConfiguration.forPersonality(comedian)
        let scienceCfg = AIInferenceConfiguration.forPersonality(scienceNerd)

        XCTAssertGreaterThan(comedianCfg.temperature, scienceCfg.temperature)
        XCTAssertNotEqual(comedian.systemPromptGuidance, chill.systemPromptGuidance)
        XCTAssertNotEqual(scienceNerd.systemPromptGuidance, comedian.systemPromptGuidance)
    }

    func testDeviceAdaptiveConfigThrottlesUnderCriticalThermalState() {
        let base = AIInferenceConfiguration(maxTokens: 640, contextLength: 8192)
        let hotDevice = DeviceCapabilities(
            totalMemoryBytes: 6 * 1024 * 1024 * 1024,
            availableMemoryBytes: 1_500 * 1024 * 1024,
            processorCount: 6,
            supportsMetal: true,
            gpuName: "Apple GPU",
            thermalState: .critical
        )
        let adapted = base.adapted(for: hotDevice)
        XCTAssertLessThanOrEqual(adapted.contextLength, 2048)
        XCTAssertLessThanOrEqual(adapted.maxTokens, 256)
    }

    func testBenchmarkQualityEvaluationChecks() {
        XCTAssertTrue(AIBenchmarkSuite.evaluateResponseQuality("Rainy walks have a weird magic to them — everything smells sharper once you get back inside."))
        XCTAssertFalse(AIBenchmarkSuite.evaluateResponseQuality("<think>hmm</think> Rain is nice."))
        XCTAssertFalse(AIBenchmarkSuite.evaluateResponseQuality("As an AI language model, I cannot walk in the rain."))
        XCTAssertFalse(AIBenchmarkSuite.evaluateResponseQuality("Ok."))
    }

    @MainActor
    func testVoiceStreamingSentenceBoundaryDetection() {
        let partial1 = "Short."
        XCTAssertNil(VoiceCompanionViewModel.findCompleteSentenceBoundary(in: partial1))

        let partial2 = "That is a genuinely fascinating question about Saturn's rings! Let's unpack it."
        let boundary = VoiceCompanionViewModel.findCompleteSentenceBoundary(in: partial2)
        XCTAssertNotNil(boundary)
        if let boundary {
            let firstSentence = String(partial2[..<boundary]).trimmingCharacters(in: .whitespacesAndNewlines)
            XCTAssertEqual(firstSentence, "That is a genuinely fascinating question about Saturn's rings!")
        }
    }
}
