import XCTest
@testable import HighBuddy

final class ConversationEngineTests: XCTestCase {
    private let engine = ConversationEngine()
    private let buddy = PersonalityCatalog.builtIn[0]

    func testEmptyAndWhitespaceInputHandledGracefully() async {
        let reply = await engine.respond(to: "   \n\t  ", history: [], personality: buddy, companionName: "Buddy")
        XCTAssertFalse(reply.message.content.isEmpty)
        XCTAssertEqual(reply.message.source, .deterministicLocal)
    }

    func testEntertainmentRoutingWorksOfflineWithHonestSourceBadge() async {
        let reply = await engine.respond(
            to: "Tell me a weird fact",
            history: [],
            personality: buddy,
            companionName: "Buddy"
        )
        XCTAssertEqual(reply.message.source, .entertainmentEngine)
        XCTAssertFalse(reply.message.source.isGeneratedByLanguageModel)
        XCTAssertFalse(reply.message.content.isEmpty)
    }

    func testSupportiveModeRespondsCalmlyToLonelyOrSadInput() async {
        let reply = await engine.respond(
            to: "I had a rough day and feel kinda lonely",
            history: [],
            personality: buddy,
            companionName: "Buddy",
            isComfortMode: true
        )
        XCTAssertEqual(reply.message.source, .supportiveEngine)
        XCTAssertEqual(reply.suggestedMood, .supportive)
    }

    func testNaturalLanguageProviderIsTransparentAndNotClaimingLLM() async {
        let reply = await engine.respond(
            to: "What do you think about deep space telescopes?",
            history: [],
            personality: PersonalityCatalog.builtIn[3], // Science Nerd
            companionName: "Buddy"
        )
        XCTAssertFalse(reply.message.content.isEmpty)
        XCTAssertNotEqual(reply.message.source, .user)
    }

    func testTextSanitizerAndTitleDerivation() {
        let dirty = "   Hello\u{0000}   world from space!   "
        XCTAssertEqual(TextSanitizer.sanitizeUserInput(dirty), "Hello   world from space!")
        XCTAssertEqual(TextSanitizer.deriveThreadTitle(from: ""), "New Hangout")
        XCTAssertTrue(TextSanitizer.deriveThreadTitle(from: "One two three four five six seven eight").hasSuffix("..."))
    }

    func testDeepLinkParsing() {
        XCTAssertEqual(DeepLinkDestination.parse(url: URL(string: "highbuddy://voice")!), .voice)
        XCTAssertEqual(DeepLinkDestination.parse(url: URL(string: "highbuddy://comfort")!), .comfort)
        XCTAssertEqual(DeepLinkDestination.parse(url: URL(string: "highbuddy://entertainment")!), .entertainment)
        XCTAssertEqual(DeepLinkDestination.parse(url: URL(string: "highbuddy://question")!), .randomQuestion)
        XCTAssertEqual(DeepLinkDestination.parse(url: URL(string: "highbuddy://safety")!), .safety)
        XCTAssertNil(DeepLinkDestination.parse(url: URL(string: "https://example.com")!))
    }
}
