import XCTest
@testable import HighBuddy

final class ContextAndResponseProcessorTests: XCTestCase {
    func testResponseProcessorStripsHiddenThinkingTracesAndRoboticPrefixes() {
        let processor = AIResponseProcessor()
        let stops = AIInferenceConfiguration.default.stopSequences

        let rawWithThink = "<think>Let me analyze the user's question step by step.</think>\n\nAs an AI language model, Saturn's rings are mostly water ice."
        let cleaned = processor.finalizeResponse(rawWithThink, stopSequences: stops)
        XCTAssertFalse(cleaned.contains("<think>"))
        XCTAssertFalse(cleaned.contains("</think>"))
        XCTAssertFalse(cleaned.lowercased().contains("as an ai language model"))
        XCTAssertTrue(cleaned.contains("Saturn's rings"))

        let unclosedThink = "<think>internal reasoning that never closed"
        let streamChunk = processor.processStreamingChunk(unclosedThink, stopSequences: stops)
        XCTAssertEqual(streamChunk.visibleText, "")
        XCTAssertTrue(streamChunk.isInsideThinking)
    }

    func testResponseProcessorCollapsesRepetitiveTailLoop() {
        let processor = AIResponseProcessor()
        let repetitive = "That sounds awesome! Let's talk about deep space astronomy today. Let's talk about deep space astronomy today. Let's talk about deep space astronomy today."
        let cleaned = processor.finalizeResponse(repetitive, stopSequences: [])
        let occurrences = cleaned.components(separatedBy: "Let's talk about deep space astronomy today").count - 1
        XCTAssertLessThanOrEqual(occurrences, 1)
    }

    func testChatTemplatesFormatChatMLGemmaAndLlama3Correctly() {
        let messages: [(role: String, content: String)] = [
            ("system", "You are Buddy."),
            ("user", "Hey!")
        ]

        let chatML = LlamaCppRuntime.formatPrompt(messages: messages, template: .chatML, suppressThinking: true)
        XCTAssertTrue(chatML.contains("<|im_start|>system"))
        XCTAssertTrue(chatML.contains("<|im_start|>assistant\n"))

        let gemma = LlamaCppRuntime.formatPrompt(messages: messages, template: .gemma, suppressThinking: false)
        XCTAssertTrue(gemma.contains("<start_of_turn>user"))
        XCTAssertTrue(gemma.hasSuffix("<start_of_turn>model\n"))

        let llama3 = LlamaCppRuntime.formatPrompt(messages: messages, template: .llama3, suppressThinking: false)
        XCTAssertTrue(llama3.contains("<|start_header_id|>user<|end_header_id|>"))
        XCTAssertTrue(llama3.hasSuffix("<|start_header_id|>assistant<|end_header_id|>\n\n"))
    }

    func testContextManagerPreventsOverflowAndSummarizesLongConversations() {
        let manager = AIContextManager()
        let buddy = PersonalityCatalog.builtIn[0]

        // Build a 40-turn long conversation
        var longHistory: [ChatMessage] = []
        for i in 1...40 {
            longHistory.append(ChatMessage(
                role: i % 2 == 1 ? .user : .assistant,
                content: "Turn \(i): talking about space telescopes, espresso brewing, and acoustic guitars in detail so tokens accumulate cleanly.",
                source: i % 2 == 1 ? .user : .localLLM
            ))
        }

        let memory = MemoryItem(
            layer: .persistent,
            category: .interests,
            content: "Loves astronomy and espresso",
            isUserApproved: true
        )

        let assembled = manager.assemble(
            userMessage: "Can you tie that back to my favorite telescope?",
            history: longHistory,
            personality: buddy,
            companionName: "Buddy",
            relevantMemories: [memory],
            contextLength: 2048,
            maxResponseTokens: 320,
            isComfortMode: false,
            summarizeOlderTurns: true
        )

        XCTAssertLessThanOrEqual(assembled.estimatedPromptTokens, 2048)
        XCTAssertTrue(assembled.includedSummary, "Expected older dropped turns to be summarized")
        XCTAssertEqual(assembled.includedMemoryCount, 1)
        XCTAssertTrue(assembled.systemPrompt.contains("Loves astronomy and espresso"))
        XCTAssertEqual(assembled.messages.last?.role, "user")
        XCTAssertLessThan(assembled.messages.count, longHistory.count)
    }

    @MainActor
    func testStreamingManagerPreventsOverlappingGenerationsAndSupportsCancel() async {
        let manager = AIStreamingManager()
        var cancelCalled = false

        let startedFirst = manager.beginStream(source: .localLLM) {
            cancelCalled = true
        }
        XCTAssertTrue(startedFirst)
        XCTAssertTrue(manager.isStreaming)

        // Second overlapping request must be rejected cleanly
        let startedSecond = manager.beginStream(source: .localLLM) {}
        XCTAssertFalse(startedSecond)

        manager.updatePartial(text: "Hello ", source: .localLLM)
        XCTAssertEqual(manager.currentPartialText, "Hello ")

        manager.cancel()
        XCTAssertFalse(manager.isStreaming)
        try? await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertTrue(cancelCalled)
    }
}
