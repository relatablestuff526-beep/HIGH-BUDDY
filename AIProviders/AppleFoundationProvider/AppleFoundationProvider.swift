import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Optional Apple Foundation Models provider (iOS 26+ with Apple Intelligence).
/// Kept available as a secondary opt-in provider — NEVER the default primary AI in HIGH BUDDY 2.0.
public struct AppleFoundationProvider: AIProvider {
    public let id = "apple.foundation_models"
    public let displayName = "Apple Foundation Models (Optional)"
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
            return .unavailable(reason: "Requires iOS 26+ with Apple Intelligence.")
        }
        #else
        return .unavailable(reason: "Optional provider — requires iOS 26 SDK with Apple Intelligence.")
        #endif
    }

    public func generateReply(
        context: AIRequestContext,
        onPartialToken: (@Sendable (String) async -> Void)?
    ) async throws -> AIGenerationResult {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), case .available = SystemLanguageModel.default.availability {
            let start = Date()
            var firstTokenMs: Double?
            let session = LanguageModelSession(instructions: context.systemPrompt)

            let historyText = context.formattedMessages
                .filter { $0.role != "system" }
                .dropLast()
                .suffix(8)
                .map { "\($0.role == "user" ? "User" : context.companionName): \($0.content)" }
                .joined(separator: "\n")

            let prompt = historyText.isEmpty
                ? context.userMessage
                : "Conversation so far:\n\(historyText)\n\nUser: \(context.userMessage)"

            var accumulated = ""
            let stream = session.streamResponse(to: prompt)
            for try await partial in stream {
                if firstTokenMs == nil {
                    firstTokenMs = Date().timeIntervalSince(start) * 1000.0
                }
                accumulated = partial.content
                await onPartialToken?(accumulated)
            }
            let elapsed = max(0.001, Date().timeIntervalSince(start))
            let finalText = accumulated.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !finalText.isEmpty else {
                throw NSError(domain: "AppleFoundationProvider", code: -1, userInfo: [NSLocalizedDescriptionKey: "Empty response"])
            }
            let approxTokens = max(1, finalText.split(separator: " ").count)
            let metrics = AIGenerationMetrics(
                providerID: id,
                modelID: "apple.system_language_model",
                promptTokens: max(1, prompt.count / 4),
                generatedTokens: approxTokens,
                timeToFirstTokenMs: firstTokenMs ?? (elapsed * 1000.0),
                totalDurationSeconds: elapsed,
                tokensPerSecond: Double(approxTokens) / elapsed,
                usedMetal: true
            )
            return AIGenerationResult(
                text: finalText,
                source: .appleFoundationModels,
                suggestedMood: context.isComfortMode ? .supportive : .happy,
                metrics: metrics
            )
        }
        #endif

        throw NSError(
            domain: "AppleFoundationProvider",
            code: -2,
            userInfo: [NSLocalizedDescriptionKey: availability.statusText]
        )
    }
}
