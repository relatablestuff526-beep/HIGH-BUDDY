import Foundation

/// Cleans raw local LLM output before displaying or speaking:
/// - Strips hidden <think>...</think> reasoning blocks (never exposes chain-of-thought traces)
/// - Trims chat template stop tokens cleanly
/// - Removes robotic customer-service openings and excessive whitespace
/// - Detects and truncates pathological n-gram repetition loops
public struct AIResponseProcessor: Sendable {
    public init() {}

    public func processStreamingChunk(_ accumulated: String, stopSequences: [String]) -> (visibleText: String, hitStopSequence: Bool, isInsideThinking: Bool) {
        var working = accumulated
        var hitStop = false

        for stop in stopSequences where !stop.isEmpty {
            if let range = working.range(of: stop) {
                working = String(working[..<range.lowerBound])
                hitStop = true
            }
        }

        // Handle hidden <think>...</think> traces from Qwen3 / Qwen3.5 models
        let (stripped, stillThinking) = stripThinkingBlocks(working)
        let cleaned = stripLeadingAssistantTokens(stripped)
        return (cleaned, hitStop, stillThinking)
    }

    public func finalizeResponse(_ raw: String, stopSequences: [String]) -> String {
        let processed = processStreamingChunk(raw, stopSequences: stopSequences).visibleText
        var text = processed.trimmingCharacters(in: .whitespacesAndNewlines)

        // Remove common robotic chatbot openings
        let roboticPrefixes = [
            "As an AI language model, ",
            "As an AI assistant, ",
            "As an AI, ",
            "Certainly! Here is ",
            "Sure! I'd be happy to help with that. ",
            "Great question! "
        ]
        for prefix in roboticPrefixes {
            if text.lowercased().hasPrefix(prefix.lowercased()) {
                text = String(text.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                if let first = text.first {
                    text = first.uppercased() + text.dropFirst()
                }
            }
        }

        text = collapseRepetitiveTail(text)
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func stripThinkingBlocks(_ input: String) -> (text: String, stillInsideThinking: Bool) {
        var result = input
        while let openRange = result.range(of: "<think>") {
            if let closeRange = result.range(of: "</think>", range: openRange.upperBound..<result.endIndex) {
                result.removeSubrange(openRange.lowerBound..<closeRange.upperBound)
            } else {
                // Currently streaming inside an unclosed <think> block; hide it from the user
                let before = String(result[..<openRange.lowerBound])
                return (before.trimmingCharacters(in: .whitespacesAndNewlines), true)
            }
        }
        // Clean stray closing tag if model emitted </think> without opening tag
        result = result.replacingOccurrences(of: "</think>", with: "")
        return (result.trimmingCharacters(in: .whitespacesAndNewlines), false)
    }

    private func stripLeadingAssistantTokens(_ input: String) -> String {
        var text = input
        for token in ["<|im_start|>assistant", "<|assistant|>", "Assistant:", "assistant\n"] {
            if text.hasPrefix(token) {
                text = String(text.dropFirst(token.count))
            }
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Truncates obvious sentence-level repetition loops sometimes produced by quantized small models.
    public func collapseRepetitiveTail(_ text: String) -> String {
        let sentences = splitSentencesPreservingPunctuation(text)
        guard sentences.count >= 2 else { return text }

        let punctSet = CharacterSet(charactersIn: ".!?… \t\n\r")
        var seen = Set<String>()
        var kept: [String] = []
        for sentence in sentences {
            let norm = sentence.lowercased().trimmingCharacters(in: punctSet)
            if norm.count > 16 && seen.contains(norm) {
                break
            }
            if !norm.isEmpty {
                seen.insert(norm)
            }
            kept.append(sentence)
        }
        return kept.joined(separator: " ")
    }

    private func splitSentencesPreservingPunctuation(_ text: String) -> [String] {
        var result: [String] = []
        var current = ""
        let terminators: Set<Character> = [".", "!", "?", "\n"]

        let chars = Array(text)
        for i in chars.indices {
            let ch = chars[i]
            current.append(ch)
            let isEnd = (i == chars.count - 1)
            let nextIsSpace = !isEnd && chars[i + 1].isWhitespace
            if terminators.contains(ch) && (isEnd || nextIsSpace || ch == "\n") {
                let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    result.append(trimmed)
                }
                current = ""
            }
        }
        let remainder = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !remainder.isEmpty {
            result.append(remainder)
        }
        return result
    }
}
