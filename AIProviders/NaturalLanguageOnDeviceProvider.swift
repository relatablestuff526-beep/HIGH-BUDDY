import Foundation
import NaturalLanguage

/// On-device Apple NaturalLanguage analysis engine (iOS 17+).
/// Performs real on-device sentiment scoring, named entity & noun extraction, and intent routing
/// without any cloud calls, API keys, or fake LLM claims.
public struct NaturalLanguageOnDeviceProvider: AIProvider {
    public let id = "apple.natural_language"
    public let displayName = "Apple NaturalLanguage (On-Device NLP)"
    public let responseSource: ResponseSource = .onDeviceNLP

    private let deterministicEngine = DeterministicConversationEngine()

    public init() {}

    public var availability: AIProviderAvailability {
        .available
    }

    public func analyzeMessage(_ text: String) -> (sentiment: Double, keywords: [String], entities: [String], isQuestion: Bool) {
        let sentimentTagger = NLTagger(tagSchemes: [.sentimentScore])
        sentimentTagger.string = text
        let (sentimentTag, _) = sentimentTagger.tag(at: text.startIndex, unit: .paragraph, scheme: .sentimentScore)
        let sentimentScore = Double(sentimentTag?.rawValue ?? "0") ?? 0.0

        let lexicalTagger = NLTagger(tagSchemes: [.lexicalClass, .nameType])
        lexicalTagger.string = text
        var keywords: [String] = []
        var entities: [String] = []

        lexicalTagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .nameType, options: [.omitWhitespace, .omitPunctuation, .joinNames]) { tag, range in
            if let tag, [.personalName, .placeName, .organizationName].contains(tag) {
                entities.append(String(text[range]))
            }
            return true
        }

        lexicalTagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lexicalClass, options: [.omitWhitespace, .omitPunctuation]) { tag, range in
            if let tag, [.noun, .verb, .adjective].contains(tag) {
                let word = String(text[range]).lowercased()
                if word.count >= 3 && !Self.stopWords.contains(word) {
                    keywords.append(word)
                }
            }
            return true
        }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        let isQuestion = trimmed.hasSuffix("?") ||
            lower.hasPrefix("what ") || lower.hasPrefix("why ") || lower.hasPrefix("how ") ||
            lower.hasPrefix("who ") || lower.hasPrefix("when ") || lower.hasPrefix("where ") ||
            lower.hasPrefix("do you ") || lower.hasPrefix("can you ") || lower.hasPrefix("would you ")

        return (sentimentScore, Array(keywords.prefix(6)), Array(entities.prefix(3)), isQuestion)
    }

    public func generateReply(
        context: AIRequestContext,
        onPartialToken: (@Sendable (String) async -> Void)?
    ) async throws -> AIGenerationResult {
        let analysis = analyzeMessage(context.userMessage)
        let result = deterministicEngine.craftContextualReply(
            context: context,
            sentiment: analysis.sentiment,
            keywords: analysis.keywords,
            entities: analysis.entities,
            isQuestion: analysis.isQuestion,
            sourceOverride: .onDeviceNLP
        )

        // Smooth progressive reveal for natural conversational pacing
        if let onPartialToken {
            let words = result.text.split(separator: " ")
            if words.count > 4 {
                var built = ""
                for (index, word) in words.enumerated() {
                    built += (index == 0 ? "" : " ") + word
                    if index % 4 == 0 || index == words.count - 1 {
                        await onPartialToken(built)
                        try? await Task.sleep(nanoseconds: 20_000_000)
                    }
                }
            } else {
                await onPartialToken(result.text)
            }
        }

        return result
    }

    private static let stopWords: Set<String> = [
        "the", "and", "that", "this", "with", "from", "have", "just", "like", "what", "when", "where",
        "about", "really", "very", "some", "more", "your", "you", "are", "was", "were", "been", "being",
        "can", "could", "would", "should", "will", "not", "but", "for", "hey", "hello", "buddy"
    ]
}
