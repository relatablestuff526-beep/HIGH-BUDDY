import Foundation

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

    public init(
        temperature: Float = 0.72,
        topP: Float = 0.90,
        topK: Int = 40,
        repetitionPenalty: Float = 1.12,
        maxTokens: Int = 384,
        contextLength: Int = 4096,
        stopSequences: [String] = ["<|im_end|>", "<|eot_id|>", "<end_of_turn>", "</s>"],
        preferMetalAcceleration: Bool = true,
        maxThreadsOverride: Int? = nil
    ) {
        self.temperature = min(max(temperature, 0.05), 1.35)
        self.topP = min(max(topP, 0.10), 0.99)
        self.topK = min(max(topK, 1), 100)
        self.repetitionPenalty = min(max(repetitionPenalty, 1.00), 1.45)
        self.maxTokens = min(max(maxTokens, 32), 1024)
        self.contextLength = min(max(contextLength, 1024), 16384)
        self.stopSequences = stopSequences
        self.preferMetalAcceleration = preferMetalAcceleration
        self.maxThreadsOverride = maxThreadsOverride
    }

    public static let `default` = AIInferenceConfiguration()

    /// Creates a coherent personality-tuned generation configuration blended with user overrides.
    public static func forPersonality(_ personality: CompanionPersonality, base: AIInferenceConfiguration = .default) -> AIInferenceConfiguration {
        let baseMaxTokens: Int = {
            switch personality.responseLength {
            case .concise: return 192
            case .balanced: return 384
            case .detailed: return 640
            }
        }()

        let tempOffset = Float((personality.humor * 0.14 + personality.energy * 0.08 - personality.formality * 0.12) * personality.personalityIntensity)
        let tunedTemp = min(max(0.66 + tempOffset, 0.35), 1.05)

        return AIInferenceConfiguration(
            temperature: tunedTemp,
            topP: personality.id == BuiltInPersonality.scienceNerd.rawValue ? 0.85 : base.topP,
            topK: personality.id == BuiltInPersonality.comedian.rawValue ? 50 : base.topK,
            repetitionPenalty: base.repetitionPenalty,
            maxTokens: min(base.maxTokens, baseMaxTokens),
            contextLength: base.contextLength,
            stopSequences: base.stopSequences,
            preferMetalAcceleration: base.preferMetalAcceleration,
            maxThreadsOverride: base.maxThreadsOverride
        )
    }

    /// Adapts context window and thread count to actual device RAM and thermal state.
    public func adapted(for capabilities: DeviceCapabilities) -> AIInferenceConfiguration {
        var copy = self
        copy.contextLength = min(copy.contextLength, capabilities.recommendedMaxContextLength)
        if capabilities.thermalState == .serious || capabilities.thermalState == .critical {
            copy.maxTokens = min(copy.maxTokens, 256)
            copy.contextLength = min(copy.contextLength, 2048)
        }
        return copy
    }
}
