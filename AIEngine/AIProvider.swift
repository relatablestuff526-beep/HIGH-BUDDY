import Foundation

public enum AIProviderAvailability: Equatable, Sendable {
    case available
    case modelNotLoaded(reason: String)
    case unavailable(reason: String)

    public var isAvailable: Bool {
        if case .available = self { return true }
        return false
    }

    public var statusText: String {
        switch self {
        case .available: return "Ready on-device"
        case .modelNotLoaded(let reason): return reason
        case .unavailable(let reason): return reason
        }
    }
}

public enum AIModelLoadState: Equatable, Sendable {
    case unloaded
    case loading(modelName: String)
    case loaded(modelName: String, memoryMB: Int, usesMetal: Bool)
    case failed(String)

    public var displayText: String {
        switch self {
        case .unloaded: return "Not loaded"
        case .loading(let name): return "Loading \(name)..."
        case .loaded(let name, let mb, let metal):
            return "\(name) • \(metal ? "Metal GPU" : "CPU") • ~\(mb) MB"
        case .failed(let msg): return "Load failed: \(msg)"
        }
    }

    public var isLoaded: Bool {
        if case .loaded = self { return true }
        return false
    }
}

public struct AIGenerationMetrics: Codable, Equatable, Sendable {
    public let providerID: String
    public let modelID: String
    public let promptTokens: Int
    public let generatedTokens: Int
    public let timeToFirstTokenMs: Double
    public let totalDurationSeconds: Double
    public let tokensPerSecond: Double
    public let usedMetal: Bool
    public let timestamp: Date

    public init(
        providerID: String,
        modelID: String,
        promptTokens: Int,
        generatedTokens: Int,
        timeToFirstTokenMs: Double,
        totalDurationSeconds: Double,
        tokensPerSecond: Double,
        usedMetal: Bool,
        timestamp: Date = Date()
    ) {
        self.providerID = providerID
        self.modelID = modelID
        self.promptTokens = promptTokens
        self.generatedTokens = generatedTokens
        self.timeToFirstTokenMs = timeToFirstTokenMs
        self.totalDurationSeconds = totalDurationSeconds
        self.tokensPerSecond = tokensPerSecond
        self.usedMetal = usedMetal
        self.timestamp = timestamp
    }
}

public struct AIRequestContext: Sendable {
    public let userMessage: String
    public let systemPrompt: String
    public let formattedMessages: [(role: String, content: String)]
    public let recentHistory: [ChatMessage]
    public let personality: CompanionPersonality
    public let companionName: String
    public let inferenceConfig: AIInferenceConfiguration
    public let isComfortMode: Bool

    public init(
        userMessage: String,
        systemPrompt: String = "",
        formattedMessages: [(role: String, content: String)] = [],
        recentHistory: [ChatMessage] = [],
        personality: CompanionPersonality,
        companionName: String,
        inferenceConfig: AIInferenceConfiguration = .default,
        isComfortMode: Bool = false
    ) {
        self.userMessage = userMessage
        self.systemPrompt = systemPrompt
        self.formattedMessages = formattedMessages
        self.recentHistory = recentHistory
        self.personality = personality
        self.companionName = companionName
        self.inferenceConfig = inferenceConfig
        self.isComfortMode = isComfortMode
    }
}

public struct AIGenerationResult: Equatable, Sendable {
    public let text: String
    public let source: ResponseSource
    public let suggestedMood: CompanionMood
    public let metrics: AIGenerationMetrics?

    public init(
        text: String,
        source: ResponseSource,
        suggestedMood: CompanionMood,
        metrics: AIGenerationMetrics? = nil
    ) {
        self.text = text
        self.source = source
        self.suggestedMood = suggestedMood
        self.metrics = metrics
    }
}

/// Modular local AI provider abstraction supporting llama.cpp, Apple Foundation Models, LiteRT-LM,
/// and lightweight on-device NLP fallbacks.
public protocol AIProvider: Sendable {
    var id: String { get }
    var displayName: String { get }
    var responseSource: ResponseSource { get }
    var availability: AIProviderAvailability { get }

    func generateReply(
        context: AIRequestContext,
        onPartialToken: (@Sendable (String) async -> Void)?
    ) async throws -> AIGenerationResult

    func cancelActiveGeneration() async
    func unloadResources() async
}

public extension AIProvider {
    func cancelActiveGeneration() async {}
    func unloadResources() async {}
}
