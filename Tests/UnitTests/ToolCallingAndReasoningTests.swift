import XCTest
@testable import HighBuddy

@MainActor
final class ToolCallingAndReasoningTests: XCTestCase {
    func testToolCallParserExtractsValidAllowlistedRequests() {
        let modelOutput = """
        Let me pull a cool space fact for you!
        <tool_call>{"name": "random_fact", "arguments": {"category": "space"}}</tool_call>
        """
        let req = AIToolCallParser.parseFirstToolCall(from: modelOutput)
        XCTAssertEqual(req?.name, .randomFact)
        XCTAssertEqual(req?.arguments["category"], "space")

        let stripped = AIToolCallParser.stripToolCallMarkup(from: modelOutput)
        XCTAssertEqual(stripped, "Let me pull a cool space fact for you!")
    }

    func testToolCallParserRejectsUnknownOrUnsafeTools() {
        let malicious = "<tool_call>{\"name\": \"run_shell_command\", \"arguments\": {\"cmd\": \"rm -rf /\"}}</tool_call>"
        XCTAssertNil(AIToolCallParser.parseFirstToolCall(from: malicious))

        let malformed = "<tool_call>{not valid json}</tool_call>"
        XCTAssertNil(AIToolCallParser.parseFirstToolCall(from: malformed))
    }

    func testToolExecutorRunsSafeLocalToolsAndEnforcesPrivacyGates() async {
        let store = PersistenceStore(inMemory: true)
        store.settings.allowPublicAPIIntegrations = false
        store.settings.notificationsEnabled = false
        let memoryManager = MemoryManager(container: store.container)
        _ = memoryManager.addPersistentMemory(content: "Loves pour-over coffee", category: .preferences)
        let sessionManager = SessionManager(store: store)
        let ambient = AmbientAudioEngine()

        let executor = AIToolExecutor(
            store: store,
            memoryManager: memoryManager,
            sessionManager: sessionManager,
            ambientEngine: ambient
        )

        // 1. Random fact local tool
        let factRes = await executor.execute(AIToolCallRequest(name: .randomFact, arguments: ["category": "space"]))
        XCTAssertTrue(factRes.succeeded)
        XCTAssertFalse(factRes.isExternalSource)
        XCTAssertFalse(factRes.output.isEmpty)

        // 2. Retrieve memories local tool
        let memRes = await executor.execute(AIToolCallRequest(name: .retrieveMemories, arguments: ["query": "coffee"]))
        XCTAssertTrue(memRes.succeeded)
        XCTAssertTrue(memRes.output.contains("coffee"))

        // 3. Read-only settings inspection
        let settingsRes = await executor.execute(AIToolCallRequest(name: .getAppSettings))
        XCTAssertTrue(settingsRes.succeeded)
        XCTAssertTrue(settingsRes.output.contains("Companion:"))

        // 4. Privacy gate blocks public lookup when allowPublicAPIIntegrations == false
        let blockedPublic = await executor.execute(AIToolCallRequest(name: .publicLookup, arguments: ["service": "wikipedia", "query": "Saturn"]))
        XCTAssertFalse(blockedPublic.succeeded)

        // 5. Authorization gate blocks reminders when notificationsEnabled == false
        let blockedReminder = await executor.execute(AIToolCallRequest(name: .scheduleReminder, arguments: ["minutes": "20"]))
        XCTAssertFalse(blockedReminder.succeeded)
    }

    func testReasoningRouterAndQwenThinkingTemplateFormatting() {
        XCTAssertFalse(AIReasoningRouter.shouldUseDeliberateReasoning(for: "Hey buddy, what's up?", mode: .automatic))
        XCTAssertTrue(AIReasoningRouter.shouldUseDeliberateReasoning(for: "Compute 17 * 24 - 58 step by step", mode: .automatic))
        XCTAssertTrue(AIReasoningRouter.shouldUseDeliberateReasoning(for: "Write a Swift function to reverse a linked list", mode: .automatic))
        XCTAssertFalse(AIReasoningRouter.shouldUseDeliberateReasoning(for: "Compute 17 * 24", mode: .fast))
        XCTAssertTrue(AIReasoningRouter.shouldUseDeliberateReasoning(for: "Hey!", mode: .deliberate))

        let msgs: [(role: String, content: String)] = [("system", "You are Buddy."), ("user", "Solve 17*24")]
        let fastPrompt = LlamaCppRuntime.formatPrompt(messages: msgs, template: .chatML, suppressThinking: true, enableDeliberateThinking: false)
        XCTAssertTrue(fastPrompt.hasSuffix("<think>\n</think>\n"))

        let deliberatePrompt = LlamaCppRuntime.formatPrompt(messages: msgs, template: .chatML, suppressThinking: false, enableDeliberateThinking: true)
        XCTAssertTrue(deliberatePrompt.hasSuffix("<think>\n"))
    }
}
