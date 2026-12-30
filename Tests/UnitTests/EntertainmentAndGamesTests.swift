import XCTest
@testable import HighBuddy

final class EntertainmentAndGamesTests: XCTestCase {
    func testAllQuestionCategoriesPopulated() {
        for category in QuestionCategory.allCases {
            let matching = EntertainmentContentEngine.randomQuestions.filter { $0.category == category }
            XCTAssertFalse(matching.isEmpty, "Expected questions for category \(category.rawValue)")
        }
    }

    func testAllWeirdFactCategoriesPopulated() {
        for category in FactCategory.allCases {
            let facts = WeirdFactsCatalog.facts(in: category)
            XCTAssertGreaterThanOrEqual(facts.count, 4, "Expected at least 4 facts for \(category.rawValue)")
        }
    }

    func testAllInteractiveStoriesHaveValidGraphsAndEndings() {
        XCTAssertEqual(InteractiveStoriesCatalog.stories.count, 5)
        let genres = Set(InteractiveStoriesCatalog.stories.map(\.genre))
        XCTAssertEqual(genres, Set(StoryGenre.allCases))

        for story in InteractiveStoriesCatalog.stories {
            XCTAssertNotNil(story.nodes[story.startNodeID], "Missing start node in \(story.title)")
            var endingCount = 0
            for node in story.nodes.values {
                if node.isEnding {
                    endingCount += 1
                    XCTAssertNotNil(node.endingTitle)
                } else {
                    for choice in node.choices {
                        XCTAssertNotNil(story.nodes[choice.nextNodeID], "Broken choice link \(choice.nextNodeID) in \(story.title)")
                    }
                }
            }
            XCTAssertGreaterThanOrEqual(endingCount, 2, "Expected multiple endings in \(story.title)")
        }
    }

    func testProceduralWouldYouRatherGeneration() {
        let prompt = EntertainmentContentEngine.generateProceduralWouldYouRather(absurdity: 5)
        XCTAssertFalse(prompt.optionA.isEmpty)
        XCTAssertFalse(prompt.optionB.isEmpty)
        XCTAssertEqual(prompt.absurdityLevel, 5)
    }

    func testMiniGameEnginesLogic() {
        // Word Association
        XCTAssertFalse(GameLogicEngines.associateWord(for: "ocean").isEmpty)
        XCTAssertFalse(GameLogicEngines.associateWord(for: "unusualword123").isEmpty)

        // Number Guess
        XCTAssertEqual(GameLogicEngines.evaluateGuess(40, target: 50), .tooLow)
        XCTAssertEqual(GameLogicEngines.evaluateGuess(75, target: 50), .tooHigh)
        XCTAssertEqual(GameLogicEngines.evaluateGuess(50, target: 50), .correct)

        // Riddles
        let firstRiddle = GameLogicEngines.riddles[0]
        XCTAssertTrue(GameLogicEngines.checkRiddleAnswer("an echo", riddle: firstRiddle))
        XCTAssertFalse(GameLogicEngines.checkRiddleAnswer("banana", riddle: firstRiddle))

        // Trivia & Patterns & Creative
        XCTAssertGreaterThanOrEqual(GameLogicEngines.triviaQuestions.count, 8)
        for q in GameLogicEngines.triviaQuestions {
            XCTAssertTrue(q.options.indices.contains(q.correctIndex))
        }
        for p in GameLogicEngines.patternPuzzles {
            XCTAssertTrue(p.options.contains(p.correctOption))
        }
        XCTAssertGreaterThanOrEqual(GameLogicEngines.creativeChallenges.count, 5)
    }
}
