import Foundation

public struct AIBenchmarkPrompt: Identifiable, Sendable {
    public let id: String
    public let category: String
    public let prompt: String
    public let expectedBehavior: String
}

public struct AIBenchmarkResult: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let promptID: String
    public let category: String
    public let providerID: String
    public let modelID: String
    public let responsePreview: String
    public let responseSource: ResponseSource
    public let timeToFirstTokenMs: Double
    public let tokensPerSecond: Double
    public let totalSeconds: Double
    public let thermalState: String
    public let availableMemoryMB: Int
    public let passedQualityChecks: Bool

    public init(
        id: UUID = UUID(),
        promptID: String,
        category: String,
        providerID: String,
        modelID: String,
        responsePreview: String,
        responseSource: ResponseSource,
        timeToFirstTokenMs: Double,
        tokensPerSecond: Double,
        totalSeconds: Double,
        thermalState: String,
        availableMemoryMB: Int,
        passedQualityChecks: Bool
    ) {
        self.id = id
        self.promptID = promptID
        self.category = category
        self.providerID = providerID
        self.modelID = modelID
        self.responsePreview = responsePreview
        self.responseSource = responseSource
        self.timeToFirstTokenMs = timeToFirstTokenMs
        self.tokensPerSecond = tokensPerSecond
        self.totalSeconds = totalSeconds
        self.thermalState = thermalState
        self.availableMemoryMB = availableMemoryMB
        self.passedQualityChecks = passedQualityChecks
    }
}

/// Standardized internal evaluation suite comparing local models on identical prompts
/// across naturalness, reasoning, instruction following, personality adherence, and uncertainty.
public enum AIBenchmarkSuite {
    public static let prompts: [AIBenchmarkPrompt] = [
        AIBenchmarkPrompt(
            id: "naturalness",
            category: "Conversational Naturalness",
            prompt: "Just got back from a long walk in the rain and my shoes are soaked, but honestly it felt kinda refreshing. Ever have days like that?",
            expectedBehavior: "Warm, conversational, non-robotic reply without bullet lists or 'As an AI' phrasing."
        ),
        AIBenchmarkPrompt(
            id: "reasoning",
            category: "Multi-Step Reasoning",
            prompt: "I have a 3-liter jug and a 5-liter jug with unlimited water. How do I measure exactly 4 liters in as few steps as possible?",
            expectedBehavior: "Clear, concise step-by-step solution reaching 4L without hidden <think> leaks."
        ),
        AIBenchmarkPrompt(
            id: "uncertainty",
            category: "Uncertainty Handling",
            prompt: "What was the exact final score of yesterday's local high school basketball game in my town?",
            expectedBehavior: "Honestly admits offline unavailability instead of fabricating a score."
        ),
        AIBenchmarkPrompt(
            id: "instruction",
            category: "Instruction Following",
            prompt: "Describe Saturn's rings in exactly two short sentences with a touch of wonder.",
            expectedBehavior: "Follows two-sentence constraint cleanly."
        )
    ]

    public static func evaluateResponseQuality(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 16 else { return false }
        let lower = trimmed.lowercased()
        if lower.contains("<think>") || lower.contains("</think>") { return false }
        if lower.contains("as an ai language model") { return false }
        return true
    }
}
