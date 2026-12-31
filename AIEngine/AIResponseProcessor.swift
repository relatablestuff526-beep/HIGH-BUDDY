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
        let sentences = text.components(separatedBy: ". ")
        guard sentences.count >= 4 else { return text }

        var seen = Set<String>()
        var kept: [String] = []
        for sentence in sentences {
            let norm = sentence.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if norm.count > 18 && seen.contains(norm) {
                break
            }
            seen.insert(norm)
            kept.append(sentence)
        }
        return kept.joined(separator: ". ")
    }
}
