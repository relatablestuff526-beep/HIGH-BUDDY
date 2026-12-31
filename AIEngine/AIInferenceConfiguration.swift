import Foundation

/// User-selectable reasoning mode controlling Qwen 3.5 thinking behavior.
public enum AIReasoningMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case automatic = "Automatic"
    case fast = "Fast"
    case deliberate = "Deliberate"

    public var id: String { rawValue }

    public var subtitle: String {
        switch self {
        case .automatic: return "Fast for casual chat, deliberate for math, logic & code"
        case .fast: return "Direct answers with lowest latency"
        case .deliberate: return "Uses internal reasoning budget before answering"
        }
    }
}

/// Automatically routes prompts to fast vs. deliberate reasoning when mode == .automatic.
public enum AIReasoningRouter {
    private static let deliberateTriggers: [String] = [
        "step by step", "step-by-step", "calculate", "solve", "equation", "derivative", "integral",
        "probability", "percentage", "how many", "prove", "proof", "logic puzzle", "riddle",
        "algorithm", "time complexity", "big o", "debug", "refactor", "write a function",
        "swift function", "python function", "function to", "linked list", "binary search",
        "implement a", "data structure", "recursion",
        "swift code", "python code", "javascript", "sql query", "regex", "architecture",
        "compare and contrast", "tradeoffs", "trade-offs", "analyze", "why does", "explain how",
        "jug", "liters", "syllogism", "deduce", "paradox"
    ]

    public static func shouldUseDeliberateReasoning(for prompt: String, mode: AIReasoningMode) -> Bool {
        switch mode {
        case .fast:
            return false
        case .deliberate:
            return true
        case .automatic:
            let lower = prompt.lowercased()
            if deliberateTriggers.contains(where: { lower.contains($0) }) {
                return true
            }
            // Detect arithmetic/algebraic expressions with operators + digits
            if lower.range(of: #"\d+\s*[\+\-\*\/\^=]\s*\d+"#, options: .regularExpression) != nil {
                return true
            }
            // Detect code blocks or explicit multi-constraint instructions
            if prompt.contains("```") || (prompt.count > 200 && prompt.contains("?")) {
                return true
            }
            return false
        }
    }
}

/// Configurable generation & runtime parameters for on-device LLM inference.
/// Clamped to coherent bounds so extreme values cannot destabilize generation.
public struct AIInferenceConfiguration: Codable, Equatable, Sendable {
    public var temperature: Float
    public var topP: Float
    public var topK: Int
    public var repetitionPenalty: Float
    public var maxTokens: Int
    public var contextLength: Int
    public var stopSequences: [String]
    public var preferMetalAcceleration: Bool
    public var maxThreadsOverride: Int?
    public var reasoningMode: AIReasoningMode
    public var thinkingTokenBudget: Int
    public var timeoutSeconds: Double

    public init(
        temperature: Float = 0.72,
        topP: Float = 0.90,
        topK: Int = 40,
        repetitionPenalty: Float = 1.12,
        maxTokens: Int = 448,
        contextLength: Int = 4096,
        stopSequences: [String] = ["<|im_end|>", "<|eot_id|>", "<end_of_turn>", "</s>"],
        preferMetalAcceleration: Bool = true,
        maxThreadsOverride: Int? = nil,
        reasoningMode: AIReasoningMode = .automatic,
        thinkingTokenBudget: Int = 256,
        timeoutSeconds: Double = 60.0
    ) {
        self.temperature = min(max(temperature, 0.05), 1.35)
        self.topP = min(max(topP, 0.10), 0.99)
        self.topK = min(max(topK, 1), 100)
        self.repetitionPenalty = min(max(repetitionPenalty, 1.00), 1.45)
        self.maxTokens = min(max(maxTokens, 32), 1536)
        self.contextLength = min(max(contextLength, 1024), 16384)
        self.stopSequences = stopSequences
        self.preferMetalAcceleration = preferMetalAcceleration
        self.maxThreadsOverride = maxThreadsOverride
        self.reasoningMode = reasoningMode
        self.thinkingTokenBudget = min(max(thinkingTokenBudget, 64), 768)
        self.timeoutSeconds = min(max(timeoutSeconds, 15.0), 180.0)
    }

    enum CodingKeys: String, CodingKey {
        case temperature, topP, topK, repetitionPenalty, maxTokens, contextLength
        case stopSequences, preferMetalAcceleration, maxThreadsOverride
        case reasoningMode, thinkingTokenBudget, timeoutSeconds
    }

    public init(from decoder: Decoder) throws {
        let d = AIInferenceConfiguration()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            temperature: try c.decodeIfPresent(Float.self, forKey: .temperature) ?? d.temperature,
            topP: try c.decodeIfPresent(Float.self, forKey: .topP) ?? d.topP,
            topK: try c.decodeIfPresent(Int.self, forKey: .topK) ?? d.topK,
            repetitionPenalty: try c.decodeIfPresent(Float.self, forKey: .repetitionPenalty) ?? d.repetitionPenalty,
            maxTokens: try c.decodeIfPresent(Int.self, forKey: .maxTokens) ?? d.maxTokens,
            contextLength: try c.decodeIfPresent(Int.self, forKey: .contextLength) ?? d.contextLength,
            stopSequences: try c.decodeIfPresent([String].self, forKey: .stopSequences) ?? d.stopSequences,
            preferMetalAcceleration: try c.decodeIfPresent(Bool.self, forKey: .preferMetalAcceleration) ?? d.preferMetalAcceleration,
            maxThreadsOverride: try c.decodeIfPresent(Int.self, forKey: .maxThreadsOverride),
            reasoningMode: try c.decodeIfPresent(AIReasoningMode.self, forKey: .reasoningMode) ?? d.reasoningMode,
            thinkingTokenBudget: try c.decodeIfPresent(Int.self, forKey: .thinkingTokenBudget) ?? d.thinkingTokenBudget,
            timeoutSeconds: try c.decodeIfPresent(Double.self, forKey: .timeoutSeconds) ?? d.timeoutSeconds
        )
    }

    public static let `default` = AIInferenceConfiguration()

    /// Creates a coherent personality-tuned generation configuration blended with user overrides.
    public static func forPersonality(_ personality: CompanionPersonality, base: AIInferenceConfiguration = .default) -> AIInferenceConfiguration {
        let baseMaxTokens: Int = {
            switch personality.responseLength {
            case .concise: return 224
            case .balanced: return 448
            case .detailed: return 768
            }
        }()

        let creativeBoost = (personality.creativity - 0.5) * 0.22
        let tempOffset = Float((personality.humor * 0.14 + personality.energy * 0.08 + creativeBoost - personality.formality * 0.14) * personality.personalityIntensity)
        let tunedTemp = min(max(0.66 + tempOffset, 0.30), 1.08)

        let tunedTopP: Float = {
            switch personality.id {
            case BuiltInPersonality.scienceNerd.rawValue: return 0.84
            case BuiltInPersonality.storyteller.rawValue: return 0.94
            case BuiltInPersonality.comedian.rawValue: return 0.93
            case BuiltInPersonality.chillCompanion.rawValue: return 0.86
            default: return base.topP
            }
        }()

        let tunedTopK: Int = {
            switch personality.id {
            case BuiltInPersonality.comedian.rawValue: return 55
            case BuiltInPersonality.storyteller.rawValue: return 50
            case BuiltInPersonality.scienceNerd.rawValue: return 32
            default: return base.topK
            }
        }()

        let tunedRepeatPenalty: Float = personality.creativity > 0.75 ? max(base.repetitionPenalty, 1.15) : base.repetitionPenalty

        return AIInferenceConfiguration(
            temperature: tunedTemp,
            topP: tunedTopP,
            topK: tunedTopK,
            repetitionPenalty: tunedRepeatPenalty,
            maxTokens: min(base.maxTokens, baseMaxTokens),
            contextLength: base.contextLength,
            stopSequences: base.stopSequences,
            preferMetalAcceleration: base.preferMetalAcceleration,
            maxThreadsOverride: base.maxThreadsOverride,
            reasoningMode: base.reasoningMode,
            thinkingTokenBudget: base.thinkingTokenBudget,
            timeoutSeconds: base.timeoutSeconds
        )
    }

    /// Adapts context window and generation limits to actual device RAM and thermal state.
    public func adapted(for capabilities: DeviceCapabilities) -> AIInferenceConfiguration {
        var copy = self
        copy.contextLength = min(copy.contextLength, capabilities.recommendedMaxContextLength)
        if capabilities.thermalState == .serious || capabilities.thermalState == .critical {
            copy.maxTokens = min(copy.maxTokens, 256)
            copy.contextLength = min(copy.contextLength, 2048)
            copy.thinkingTokenBudget = min(copy.thinkingTokenBudget, 128)
        }
        return copy
    }
}
