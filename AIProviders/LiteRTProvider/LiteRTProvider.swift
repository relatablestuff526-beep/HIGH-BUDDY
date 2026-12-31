import Foundation

/// Modular Google AI Edge LiteRT-LM provider abstraction (`google-ai-edge/LiteRT-LM` v0.21.0+).
/// Evaluates `.litertlm` edge bundles (such as Gemma 4 E2B/E4B LiteRT packages).
/// Reports honest availability unless the optional `LiteRTLM` SwiftPM binary package is linked.
public struct LiteRTProvider: AIProvider {
    public let id = "google.litert_lm"
    public let displayName = "LiteRT-LM (Google AI Edge — Optional)"
    public let responseSource: ResponseSource = .liteRT

    public init() {}

    public var availability: AIProviderAvailability {
        #if canImport(LiteRTLM)
        return .modelNotLoaded(reason: "LiteRT-LM runtime linked; download a .litertlm bundle to activate.")
        #else
        return .unavailable(reason: "Modular provider ready for google-ai-edge/LiteRT-LM v0.21.0+ (.litertlm bundles); llama.cpp GGUF is the active primary runtime.")
        #endif
    }

    public func generateReply(
        context: AIRequestContext,
        onPartialToken: (@Sendable (String) async -> Void)?
    ) async throws -> AIGenerationResult {
        throw NSError(
            domain: "LiteRTProvider",
            code: -1,
            userInfo: [NSLocalizedDescriptionKey: availability.statusText]
        )
    }
}
