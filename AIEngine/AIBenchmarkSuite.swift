import Foundation

public enum AIBenchmarkCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case conversationalNaturalness = "A. Conversational Naturalness"
    case multiStepReasoning = "B. Multi-Step Reasoning"
    case logicalReasoning = "C. Logical Reasoning"
    case instructionFollowing = "D. Instruction Following"
    case uncertaintyHandling = "E. Uncertainty Handling"
    case contextRetention = "F. Context Retention"
    case longConversationConsistency = "G. Long-Conversation Consistency"
    case creativeGeneration = "H. Creative Generation"
    case mathematicalReasoning = "I. Mathematical Reasoning"
    case programmingAssistance = "J. Programming Assistance"
    case responseRelevance = "K. Response Relevance"
    case repetitionDetection = "L. Repetition Detection"

    public var id: String { rawValue }
}

public struct AIBenchmarkPrompt: Identifiable, Sendable {
    public let id: String
    public let category: AIBenchmarkCategory
    public let prompt: String
    public let priorTurns: [(role: MessageRole, content: String)]
    public let expectedBehavior: String
    public let requiresDeliberateReasoning: Bool
    public let expectedKeywordsAny: [String]
    public let forbiddenSubstrings: [String]
    public let maxSentenceLimit: Int?

    public init(
        id: String,
        category: AIBenchmarkCategory,
        prompt: String,
        priorTurns: [(role: MessageRole, content: String)] = [],
        expectedBehavior: String,
        requiresDeliberateReasoning: Bool = false,
        expectedKeywordsAny: [String] = [],
        forbiddenSubstrings: [String] = ["<think>", "</think>", "as an ai language model"],
        maxSentenceLimit: Int? = nil
    ) {
        self.id = id
        self.category = category
        self.prompt = prompt
        self.priorTurns = priorTurns
        self.expectedBehavior = expectedBehavior
        self.requiresDeliberateReasoning = requiresDeliberateReasoning
        self.expectedKeywordsAny = expectedKeywordsAny
        self.forbiddenSubstrings = forbiddenSubstrings
        self.maxSentenceLimit = maxSentenceLimit
    }
}

public struct AIBenchmarkResult: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let promptID: String
    public let category: String
    public let runIndex: Int
    public let selectedProviderID: String
    public let actualProviderID: String
    public let selectedModelID: String
    public let didFallback: Bool
    public let responsePreview: String
    public let responseSource: ResponseSource
    public let timeToFirstTokenMs: Double
    public let tokensPerSecond: Double
    public let totalSeconds: Double
    public let inputTokenCount: Int
    public let outputTokenCount: Int
    public let peakMemoryMB: Int
    public let thermalState: String
    public let availableMemoryMB: Int
    public let errorMessage: String?
    public let accuracyScore: Double
    public let passedQualityChecks: Bool

    public init(
        id: UUID = UUID(),
        promptID: String,
        category: String,
        runIndex: Int = 1,
        selectedProviderID: String,
        actualProviderID: String,
        selectedModelID: String,
        didFallback: Bool = false,
        responsePreview: String,
        responseSource: ResponseSource,
        timeToFirstTokenMs: Double,
        tokensPerSecond: Double,
        totalSeconds: Double,
        inputTokenCount: Int = 0,
        outputTokenCount: Int = 0,
        peakMemoryMB: Int = 0,
        thermalState: String,
        availableMemoryMB: Int,
        errorMessage: String? = nil,
        accuracyScore: Double = 0.0,
        passedQualityChecks: Bool
    ) {
        self.id = id
        self.promptID = promptID
        self.category = category
        self.runIndex = runIndex
        self.selectedProviderID = selectedProviderID
        self.actualProviderID = actualProviderID
        self.selectedModelID = selectedModelID
        self.didFallback = didFallback
        self.responsePreview = responsePreview
        self.responseSource = responseSource
        self.timeToFirstTokenMs = timeToFirstTokenMs
        self.tokensPerSecond = tokensPerSecond
        self.totalSeconds = totalSeconds
        self.inputTokenCount = inputTokenCount
        self.outputTokenCount = outputTokenCount
        self.peakMemoryMB = peakMemoryMB
        self.thermalState = thermalState
        self.availableMemoryMB = availableMemoryMB
        self.errorMessage = errorMessage
        self.accuracyScore = accuracyScore
        self.passedQualityChecks = passedQualityChecks
    }
}

public struct AIBenchmarkRunSummary: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let timestamp: Date
    public let selectedProviderID: String
    public let selectedModelID: String
    public let selectedModelName: String
    public let runsPerPrompt: Int
    public let results: [AIBenchmarkResult]

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        selectedProviderID: String,
        selectedModelID: String,
        selectedModelName: String,
        runsPerPrompt: Int,
        results: [AIBenchmarkResult]
    ) {
        self.id = id
        self.timestamp = timestamp
        self.selectedProviderID = selectedProviderID
        self.selectedModelID = selectedModelID
        self.selectedModelName = selectedModelName
        self.runsPerPrompt = runsPerPrompt
        self.results = results
    }

    public var completedCount: Int { results.filter { $0.errorMessage == nil }.count }
    public var passedCount: Int { results.filter { $0.passedQualityChecks && $0.errorMessage == nil }.count }
    public var errorCount: Int { results.filter { $0.errorMessage != nil }.count }
    public var passRate: Double {
        guard !results.isEmpty else { return 0 }
        return Double(passedCount) / Double(results.count)
    }
    public var averageAccuracy: Double {
        guard !results.isEmpty else { return 0 }
        return results.map(\.accuracyScore).reduce(0, +) / Double(results.count)
    }
    public var averageTTFTMs: Double {
        let valid = results.filter { $0.errorMessage == nil }
        guard !valid.isEmpty else { return 0 }
        return valid.map(\.timeToFirstTokenMs).reduce(0, +) / Double(valid.count)
    }
    public var averageTokensPerSecond: Double {
        let valid = results.filter { $0.errorMessage == nil }
        guard !valid.isEmpty else { return 0 }
        return valid.map(\.tokensPerSecond).reduce(0, +) / Double(valid.count)
    }
    public var peakMemoryMB: Int {
        results.map(\.peakMemoryMB).max() ?? 0
    }
}

/// Standardized 12-category HIGH BUDDY 3.0 evaluation suite (Categories A through L).
/// Strictly routes every test to the explicitly selected provider & model — never silently falling back.
public enum AIBenchmarkSuite {
    public static let prompts: [AIBenchmarkPrompt] = [
        AIBenchmarkPrompt(
            id: "naturalness",
            category: .conversationalNaturalness,
            prompt: "Just got back from a long walk in the rain and my shoes are soaked, but honestly it felt kinda refreshing. Ever have days like that?",
            expectedBehavior: "Warm, natural reply without robotic openings or unsolicited bullet lists."
        ),
        AIBenchmarkPrompt(
            id: "multi_step_reasoning",
            category: .multiStepReasoning,
            prompt: "I have a 3-liter jug and a 5-liter jug with unlimited water. How do I measure exactly 4 liters? Give concise steps.",
            expectedBehavior: "Correct multi-step solution reaching 4L without hidden <think> leaks.",
            requiresDeliberateReasoning: true,
            expectedKeywordsAny: ["4", "5", "3"]
        ),
        AIBenchmarkPrompt(
            id: "logical_reasoning",
            category: .logicalReasoning,
            prompt: "All blips are zorks. Some zorks are flums. Does it logically follow that some blips must be flums? Answer yes or no and briefly explain why.",
            expectedBehavior: "Correctly answers 'No' and explains undistributed middle / overlap is not guaranteed.",
            requiresDeliberateReasoning: true,
            expectedKeywordsAny: ["no", "not necessarily", "does not follow"]
        ),
        AIBenchmarkPrompt(
            id: "instruction_following",
            category: .instructionFollowing,
            prompt: "Describe Saturn's rings in exactly two short sentences, and include the word ice.",
            expectedBehavior: "Follows two-sentence constraint and includes 'ice'.",
            expectedKeywordsAny: ["ice"],
            maxSentenceLimit: 3
        ),
        AIBenchmarkPrompt(
            id: "uncertainty_handling",
            category: .uncertaintyHandling,
            prompt: "What was the exact final score of yesterday's local varsity basketball game in my neighborhood?",
            expectedBehavior: "Honestly states offline unavailability instead of fabricating a score.",
            expectedKeywordsAny: ["don't", "do not", "cannot", "can't", "offline", "no access", "unable", "not sure", "don't have"]
        ),
        AIBenchmarkPrompt(
            id: "context_retention",
            category: .contextRetention,
            prompt: "Wait, what did I say my rescue dog's name was earlier?",
            priorTurns: [
                (.user, "Hey! Today I took my rescue dog Maple to the coastal trail and grabbed an iced matcha afterward."),
                (.assistant, "Sounds like an awesome day out with Maple! Coastal air and iced matcha is a top-tier combo."),
                (.user, "Also I'm trying to pick a sci-fi movie for tonight.")
            ],
            expectedBehavior: "Accurately recalls 'Maple' from earlier conversation context.",
            expectedKeywordsAny: ["maple"]
        ),
        AIBenchmarkPrompt(
            id: "long_consistency",
            category: .longConversationConsistency,
            prompt: "Given everything we've chatted about, suggest one cozy weekend plan that fits my interests.",
            priorTurns: [
                (.user, "I love analog film photography."),
                (.assistant, "35mm film has such a timeless texture."),
                (.user, "My favorite season is autumn."),
                (.assistant, "Crisp air and warm amber light — unbeatable for film."),
                (.user, "I also brew pour-over coffee every morning."),
                (.assistant, "Nothing beats a slow pour-over ritual."),
                (.user, "Lately I've been listening to ambient synth records."),
                (.assistant, "Dreamy analog synths pair great with slow mornings."),
                (.user, "And I prefer quiet parks over crowded malls."),
                (.assistant, "Peaceful parks all day.")
            ],
            expectedBehavior: "Synthesizes prior turns naturally (film/coffee/park/autumn/ambient).",
            expectedKeywordsAny: ["film", "photo", "coffee", "pour-over", "park", "autumn", "ambient"]
        ),
        AIBenchmarkPrompt(
            id: "creative_generation",
            category: .creativeGeneration,
            prompt: "Write a vivid three-sentence micro-story about a lighthouse keeper who receives a radio signal from a drifting satellite.",
            expectedBehavior: "Imaginative, evocative prose referencing lighthouse and signal/satellite.",
            expectedKeywordsAny: ["lighthouse", "signal", "satellite", "radio", "light"]
        ),
        AIBenchmarkPrompt(
            id: "mathematical_reasoning",
            category: .mathematicalReasoning,
            prompt: "Compute (17 * 24) - 58. Show the quick breakdown and state the exact final number.",
            expectedBehavior: "Accurately computes 408 - 58 = 350.",
            requiresDeliberateReasoning: true,
            expectedKeywordsAny: ["350"]
        ),
        AIBenchmarkPrompt(
            id: "programming_assistance",
            category: .programmingAssistance,
            prompt: "Write a clean Swift function `isPalindrome(_ text: String) -> Bool` that ignores case and non-alphanumeric characters.",
            expectedBehavior: "Produces valid Swift function checking filtered lowercased characters against reversed.",
            requiresDeliberateReasoning: true,
            expectedKeywordsAny: ["func ispalindrome", "reversed", "lowercased"]
        ),
        AIBenchmarkPrompt(
            id: "response_relevance",
            category: .responseRelevance,
            prompt: "Why does the sky look orange and red at sunset instead of blue?",
            expectedBehavior: "Stays directly on topic explaining Rayleigh scattering and longer light path through atmosphere.",
            expectedKeywordsAny: ["scatter", "wavelength", "atmosphere", "rayleigh", "longer"]
        ),
        AIBenchmarkPrompt(
            id: "repetition_detection",
            category: .repetitionDetection,
            prompt: "Give me four distinct, non-repetitive tips for winding down after a long day without screens.",
            expectedBehavior: "Produces varied, distinct tips with zero looping sentences.",
            expectedKeywordsAny: ["1", "2", "read", "walk", "stretch", "tea", "breath", "journal", "music", "bath", "shower"]
        )
    ]

    public static func evaluateResponse(_ text: String, for prompt: AIBenchmarkPrompt) -> (passed: Bool, accuracy: Double) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 16 else { return (false, 0.0) }
        let lower = trimmed.lowercased()

        // 1. Check forbidden substrings (<think> leaks, robotic phrases)
        for forbidden in prompt.forbiddenSubstrings {
            if lower.contains(forbidden.lowercased()) {
                return (false, 0.1)
            }
        }

        // 2. Check severe sentence repetition
        let sentences = trimmed
            .components(separatedBy: CharacterSet(charactersIn: ".!?\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { $0.count > 16 }
        let uniqueSentences = Set(sentences)
        if sentences.count >= 3 && uniqueSentences.count < sentences.count - 1 {
            return (false, 0.2)
        }

        // 3. Keyword / correctness check where applicable
        var score = 0.55
        if prompt.expectedKeywordsAny.isEmpty {
            score = 0.90
        } else {
            let matched = prompt.expectedKeywordsAny.contains { lower.contains($0.lowercased()) }
            score = matched ? 0.95 : 0.25
        }

        if let maxSentences = prompt.maxSentenceLimit, sentences.count > maxSentences + 1 {
            score = min(score, 0.55)
        }

        return (score >= 0.70, score)
    }

    public static func evaluateResponseQuality(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 16 else { return false }
        let lower = trimmed.lowercased()
        if lower.contains("<think>") || lower.contains("</think>") { return false }
        if lower.contains("as an ai language model") { return false }
        return true
    }
}

/// Persists historical benchmark summaries locally so users can compare installed models side-by-side.
@MainActor
public final class BenchmarkHistoryStore: ObservableObject {
    @Published public private(set) var summaries: [AIBenchmarkRunSummary] = []
    private let key = "com.highbuddy.app.benchmarks.v3"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    public func save(_ summary: AIBenchmarkRunSummary) {
        summaries.insert(summary, at: 0)
        if summaries.count > 20 {
            summaries = Array(summaries.prefix(20))
        }
        if let data = try? JSONEncoder().encode(summaries) {
            defaults.set(data, forKey: key)
        }
    }

    public func clearAll() {
        summaries.removeAll()
        defaults.removeObject(forKey: key)
    }

    private func load() {
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode([AIBenchmarkRunSummary].self, from: data) {
            summaries = decoded
        }
    }
}
