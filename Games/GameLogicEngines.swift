import Foundation

/// Pure, testable offline game logic & data powering all 8 HIGH BUDDY mini games.
public enum GameLogicEngines {

    // MARK: - 1. Word Association
    public static let wordAssociationPairs: [String: [String]] = [
        "ocean": ["wave", "coral", "horizon", "breeze", "dolphin"],
        "space": ["nebula", "orbit", "gravity", "starlight", "comet"],
        "music": ["rhythm", "melody", "vinyl", "harmony", "echo"],
        "forest": ["moss", "canopy", "lantern", "pine", "owl"],
        "rain": ["umbrella", "petrichor", "window", "cozy", "cloud"],
        "coffee": ["steam", "morning", "roast", "mug", "cafe"],
        "dream": ["floating", "surreal", "moonlight", "portal", "glow"],
        "pizza": ["basil", "crust", "midnight", "oven", "cheese"]
    ]

    public static func associateWord(for input: String) -> String {
        let lower = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let matches = wordAssociationPairs[lower], let pick = matches.randomElement() {
            return pick
        }
        for (key, values) in wordAssociationPairs where lower.contains(key) || values.contains(lower) {
            let candidates = ([key] + values).filter { $0 != lower }
            if let pick = candidates.randomElement() { return pick }
        }
        let fallbackAssociations = ["starlight", "echo", "horizon", "velocity", "aurora", "ripple", "canvas", "drift", "spark", "meadow"]
        return fallbackAssociations[abs(lower.hashValue) % fallbackAssociations.count]
    }

    // MARK: - 2. Trivia
    public struct TriviaQuestion: Identifiable, Sendable {
        public let id: String
        public let category: String
        public let question: String
        public let options: [String]
        public let correctIndex: Int
        public let explanation: String
    }

    public static let triviaQuestions: [TriviaQuestion] = [
        TriviaQuestion(id: "t1", category: "Space", question: "Which planet has the most prominent system of icy rings?", options: ["Mars", "Saturn", "Mercury", "Venus"], correctIndex: 1, explanation: "Saturn's rings span up to 282,000 km across yet are often only tens of meters thick."),
        TriviaQuestion(id: "t2", category: "Animals", question: "How many hearts does an octopus have?", options: ["1", "2", "3", "4"], correctIndex: 2, explanation: "Two hearts pump blood to the gills and one pumps it to the rest of the body."),
        TriviaQuestion(id: "t3", category: "Science", question: "What is the chemical symbol for Gold?", options: ["Gd", "Go", "Ag", "Au"], correctIndex: 3, explanation: "Au comes from the Latin word 'aurum', meaning shining dawn."),
        TriviaQuestion(id: "t4", category: "Nature", question: "Which fruit is botanically classified as a berry?", options: ["Strawberry", "Banana", "Raspberry", "Blackberry"], correctIndex: 1, explanation: "Bananas develop from a single flower with one ovary, making them true botanical berries."),
        TriviaQuestion(id: "t5", category: "Tech", question: "What was the very first literal computer 'bug' taped into the 1947 Harvard Mark II logbook?", options: ["A beetle", "A moth", "An ant", "A cricket"], correctIndex: 1, explanation: "Engineers found a real moth lodged in a relay switch."),
        TriviaQuestion(id: "t6", category: "Geography", question: "Which ocean is the deepest on Earth?", options: ["Atlantic", "Indian", "Pacific", "Arctic"], correctIndex: 2, explanation: "The Mariana Trench in the Pacific plunges nearly 11,000 meters deep."),
        TriviaQuestion(id: "t7", category: "Music", question: "How many standard keys are on a full-size piano?", options: ["76", "84", "88", "92"], correctIndex: 2, explanation: "A standard grand or upright piano has 52 white keys and 36 black keys = 88 total."),
        TriviaQuestion(id: "t8", category: "Physics", question: "Approximately how long does sunlight take to reach Earth?", options: ["8 seconds", "8 minutes", "80 minutes", "8 hours"], correctIndex: 1, explanation: "Light travels ~150 million km from the Sun to Earth in about 8 minutes and 20 seconds.")
    ]

    // MARK: - 3. Riddles
    public struct Riddle: Identifiable, Sendable {
        public let id: String
        public let question: String
        public let acceptedAnswers: [String]
        public let displayAnswer: String
        public let hint: String
    }

    public static let riddles: [Riddle] = [
        Riddle(id: "r1", question: "I speak without a mouth and hear without ears. I have nobody, but I come alive with wind. What am I?", acceptedAnswers: ["echo", "an echo"], displayAnswer: "An echo", hint: "Shout in a canyon and you'll meet me."),
        Riddle(id: "r2", question: "The more of me you take, the more you leave behind. What am I?", acceptedAnswers: ["footsteps", "steps", "a footstep"], displayAnswer: "Footsteps", hint: "Look behind you when walking on a sandy beach."),
        Riddle(id: "r3", question: "I have cities, but no houses. I have mountains, but no trees. I have water, but no fish. What am I?", acceptedAnswers: ["map", "a map"], displayAnswer: "A map", hint: "Travelers fold me or open me on their phone."),
        Riddle(id: "r4", question: "What gets wetter the more it dries?", acceptedAnswers: ["towel", "a towel"], displayAnswer: "A towel", hint: "You reach for it right after a shower."),
        Riddle(id: "r5", question: "I have keys that open no locks and space without a room. You can enter, yet never go outside. What am I?", acceptedAnswers: ["keyboard", "a keyboard"], displayAnswer: "A keyboard", hint: "Writers and coders tap on me all day."),
        Riddle(id: "r6", question: "What belongs to you, yet everyone else uses it way more than you do?", acceptedAnswers: ["name", "your name", "my name"], displayAnswer: "Your name", hint: "Friends call it when they want your attention.")
    ]

    public static func checkRiddleAnswer(_ userAnswer: String, riddle: Riddle) -> Bool {
        let cleaned = userAnswer.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return riddle.acceptedAnswers.contains { cleaned == $0 || cleaned.contains($0) }
    }

    // MARK: - 4. Pattern Recognition
    public struct PatternPuzzle: Identifiable, Sendable {
        public let id: String
        public let sequence: [String]
        public let options: [String]
        public let correctOption: String
        public let ruleExplanation: String
    }

    public static let patternPuzzles: [PatternPuzzle] = [
        PatternPuzzle(id: "p1", sequence: ["2", "4", "8", "16", "?"], options: ["24", "32", "30", "20"], correctOption: "32", ruleExplanation: "Each number doubles the previous one."),
        PatternPuzzle(id: "p2", sequence: ["3", "6", "11", "18", "?"], options: ["25", "27", "29", "24"], correctOption: "27", ruleExplanation: "Differences grow by +3, +5, +7, +9."),
        PatternPuzzle(id: "p3", sequence: ["1", "1", "2", "3", "5", "?"], options: ["7", "8", "9", "6"], correctOption: "8", ruleExplanation: "Fibonacci sequence: add the two previous numbers."),
        PatternPuzzle(id: "p4", sequence: ["🌙", "⭐️", "🌙", "⭐️", "⭐️", "🌙", "?"], options: ["🌙", "⭐️", "☀️", "☁️"], correctOption: "⭐️", ruleExplanation: "Each moon is followed by an increasing cluster of stars."),
        PatternPuzzle(id: "p5", sequence: ["100", "91", "82", "73", "?"], options: ["66", "64", "65", "63"], correctOption: "64", ruleExplanation: "Subtract 9 each step."),
        PatternPuzzle(id: "p6", sequence: ["A", "C", "F", "J", "?"], options: ["N", "O", "P", "M"], correctOption: "O", ruleExplanation: "Skip 1, then 2, then 3, then 4 letters (+2, +3, +4, +5).")
    ]

    // MARK: - 5. Number Guess Evaluation
    public enum GuessFeedback: Equatable, Sendable {
        case tooLow
        case tooHigh
        case correct
    }

    public static func evaluateGuess(_ guess: Int, target: Int) -> GuessFeedback {
        if guess < target { return .tooLow }
        if guess > target { return .tooHigh }
        return .correct
    }

    // MARK: - 6. Creative Challenges
    public static let creativeChallenges: [String] = [
        "Invent a brand-new holiday celebrated in November — give it a name, a cozy tradition, and an official snack.",
        "Describe your favorite color to an alien visitor without naming any objects of that color.",
        "Write a 2-sentence movie pitch starring a retired lighthouse keeper and a very polite raccoon.",
        "Design the ultimate cozy treehouse in 3 bullet points.",
        "Rename three everyday objects (like a toaster, umbrella, or pillow) as if they were legendary fantasy artifacts.",
        "Come up with a 3-song soundtrack for floating through Saturn's rings."
    ]
}
