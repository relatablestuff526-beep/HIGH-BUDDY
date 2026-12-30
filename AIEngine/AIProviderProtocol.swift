import Foundation

public enum AIProviderAvailability: Equatable, Sendable {
    case available
    case unavailable(reason: String)

    public var isAvailable: Bool {
        if case .available = self { return true }
        return false
    }

    public var statusText: String {
        switch self {
        case .available: return "Available on this device"
        case .unavailable(let reason): return reason
        }
    }
}

public struct AIRequestContext: Sendable {
    public let userMessage: String
    public let recentHistory: [ChatMessage]
    public let personality: CompanionPersonality
    public let companionName: String
    public let isComfortMode: Bool

    public init(
        userMessage: String,
        recentHistory: [ChatMessage],
        personality: CompanionPersonality,
        companionName: String,
        isComfortMode: Bool = false
    ) {
        self.userMessage = userMessage
        self.recentHistory = recentHistory
        self.personality = personality
        self.companionName = companionName
        self.isComfortMode = isComfortMode
    }
}

public struct AIGenerationResult: Equatable, Sendable {
    public let text: String
    public let source: ResponseSource
    public let suggestedMood: CompanionMood

    public init(text: String, source: ResponseSource, suggestedMood: CompanionMood) {
        self.text = text
        self.source = source
        self.suggestedMood = suggestedMood
    }
}

/// Modular protocol allowing future local models (e.g. Foundation Models, MLX, CoreML)
/// to be added without rewriting the conversation or voice layers.
public protocol AIProvider: Sendable {
    var id: String { get }
    var displayName: String { get }
    var responseSource: ResponseSource { get }
    var availability: AIProviderAvailability { get }

    func generateReply(
        context: AIRequestContext,
        onPartialToken: (@Sendable (String) async -> Void)?
    ) async throws -> AIGenerationResult
}
