import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Apple on-device Foundation Models provider (iOS 26+ with Apple Intelligence).
/// Cleanly compiles on iOS 17/18 SDKs and reports honest availability without fake AI claims.
public struct FoundationModelsProvider: AIProvider {
    public let id = "apple.foundation_models"
    public let displayName = "Apple Foundation Models (On-Device)"
    public let responseSource: ResponseSource = .appleFoundationModels

    public init() {}

    public var availability: AIProviderAvailability {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return .available
            case .unavailable(let reason):
                return .unavailable(reason: "Apple Intelligence unavailable: \(String(describing: reason))")
            @unknown default:
                return .unavailable(reason: "Apple Foundation Models currently unavailable on this device.")
            }
        } else {
            return .unavailable(reason: "Requires iOS 26 or later with Apple Intelligence.")
        }
        #else
        return .unavailable(reason: "Built with iOS SDK without FoundationModels framework; using on-device NLP & local engines.")
        #endif
    }

    public func generateReply(
        context: AIRequestContext,
        onPartialToken: (@Sendable (String) async -> Void)?
    ) async throws -> AIGenerationResult {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), case .available = SystemLanguageModel.default.availability {
            let instructions = """
            Your name is \(context.companionName).
            \(context.personality.systemPromptGuidance)
            \(context.isComfortMode ? "The user is in Comfort Mode. Use ultra-calm, brief, grounding language." : "")
            """
            let session = LanguageModelSession(instructions: instructions)
            let historySnippet = context.recentHistory.suffix(6).map { msg in
                "\(msg.role == .user ? "User" : context.companionName): \(msg.content)"
            }.joined(separator: "\n")

            let prompt = historySnippet.isEmpty
                ? context.userMessage
                : "Recent context:\n\(historySnippet)\n\nUser now says: \(context.userMessage)"

            var accumulated = ""
            let stream = session.streamResponse(to: prompt)
            for try await partial in stream {
                accumulated = partial.content
                if let onPartialToken {
                    await onPartialToken(accumulated)
                }
            }
            let finalText = accumulated.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !finalText.isEmpty else {
                throw NSError(domain: "FoundationModelsProvider", code: -1, userInfo: [NSLocalizedDescriptionKey: "Empty model output"])
            }
            return AIGenerationResult(
                text: finalText,
                source: .appleFoundationModels,
                suggestedMood: context.isComfortMode ? .supportive : .happy
            )
        }
        #endif

        throw NSError(
            domain: "FoundationModelsProvider",
            code: -2,
            userInfo: [NSLocalizedDescriptionKey: availability.statusText]
        )
    }
}
