import Foundation

/// Builds intelligent, token-budgeted prompt contexts for local LLMs (HIGH BUDDY 3.0):
/// - Preserves topic continuity & follow-up references across recent turns
/// - Automatically compresses & summarizes older turns to prevent KV-cache overflow
/// - Injects ONLY relevance-scored persistent & session memories and records supplied memories honestly
/// - Adds long-conversation personality consistency anchors so persona never drifts
/// - Appends optional structured tool definitions when tool calling is enabled
public struct AIContextManager: Sendable {
    public init() {}

    public struct AssembledPrompt: Sendable {
        public let systemPrompt: String
        public let messages: [(role: String, content: String)]
        public let estimatedPromptTokens: Int
        public let includedSummary: Bool
        public let includedMemoryCount: Int
        public let suppliedMemories: [MemoryItem]
        public let activeTopics: [String]
    }

    public func estimateTokens(_ text: String) -> Int {
        // Conservative ~3.6 chars/token estimate for Qwen / Gemma / Llama BPE tokenizers
        max(1, Int(ceil(Double(text.utf8.count) / 3.6)))
    }

    public func assemble(
        userMessage: String,
        history: [ChatMessage],
        personality: CompanionPersonality,
        companionName: String,
        relevantMemories: [MemoryItem],
        contextLength: Int,
        maxResponseTokens: Int,
        isComfortMode: Bool,
        summarizeOlderTurns: Bool = true,
        toolsPromptAppendix: String? = nil,
        activeTopics: [String] = []
    ) -> AssembledPrompt {
        let promptTokenBudget = max(512, contextLength - maxResponseTokens - 128)

        // 1. Core behavioral system prompt (personality + conversational craftsmanship + independent safety rules)
        var systemParts: [String] = []
        systemParts.append(buildCoreSystemPrompt(
            companionName: companionName,
            personality: personality,
            isComfortMode: isComfortMode
        ))

        // 2. Active conversation topics (short-term state)
        let derivedTopics = activeTopics.isEmpty ? extractRecentTopics(from: history) : activeTopics
        if !derivedTopics.isEmpty {
            systemParts.append("Active topics in this hangout: \(derivedTopics.prefix(5).joined(separator: ", ")).")
        }

        // 3. Relevant user-approved persistent & session memories (strictly supplied — never fabricated)
        if !relevantMemories.isEmpty {
            let memLines = relevantMemories.map { item in
                let prefix = item.layer == .session ? "[This session]" : "[Approved memory]"
                return "- \(prefix) \(item.content)"
            }.joined(separator: "\n")
            systemParts.append("Verified memories supplied for this message (use naturally only if helpful; never claim to remember anything not listed here or in recent messages):\n\(memLines)")
        }

        // 4. Optional structured tool definitions (allowlisted safe local/public tools only)
        if let toolsPromptAppendix, !toolsPromptAppendix.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            systemParts.append(toolsPromptAppendix)
        }

        // 5. Filter prior turns (exclude empty/duplicate trailing user message)
        let priorTurns = history.filter { $0.role == .user || $0.role == .assistant }
        let systemBase = systemParts.joined(separator: "\n\n")
        let baseTokens = estimateTokens(systemBase) + estimateTokens(userMessage) + 64

        // 6. Sliding window: keep most recent turns verbatim within budget; compress/summarize older turns if overflowing
        var keptRecent: [ChatMessage] = []
        var usedTokens = baseTokens
        var splitIndex = priorTurns.count

        for idx in stride(from: priorTurns.count - 1, through: 0, by: -1) {
            let msg = priorTurns[idx]
            let msgTokens = estimateTokens(msg.content) + 12
            if usedTokens + msgTokens > Int(Double(promptTokenBudget) * 0.80) && keptRecent.count >= 2 {
                break
            }
            keptRecent.insert(msg, at: 0)
            usedTokens += msgTokens
            splitIndex = idx
        }

        var includedSummary = false
        if summarizeOlderTurns && splitIndex > 0 {
            let olderSlice = Array(priorTurns[0..<splitIndex])
            let summary = summarizeConversationTurns(olderSlice, maxChars: 440)
            if !summary.isEmpty {
                systemParts.append("Earlier in this conversation (compressed summary):\n\(summary)")
                includedSummary = true
            }
        }

        // 7. Long-conversation personality consistency anchor (prevents drift on 10+ turn conversations)
        if priorTurns.count >= 10 {
            systemParts.append(personality.consistencyAnchor)
        }

        let finalSystemPrompt = systemParts.joined(separator: "\n\n")

        var formattedMessages: [(role: String, content: String)] = []
        formattedMessages.append(("system", finalSystemPrompt))
        for msg in keptRecent {
            let role = msg.role == .user ? "user" : "assistant"
            formattedMessages.append((role, msg.content))
        }
        // Append the current user message if not already the last item in history
        if keptRecent.last?.role != .user || keptRecent.last?.content != userMessage {
            formattedMessages.append(("user", userMessage))
        }

        let totalEstimated = formattedMessages.reduce(0) { $0 + estimateTokens($1.content) + 8 }
        return AssembledPrompt(
            systemPrompt: finalSystemPrompt,
            messages: formattedMessages,
            estimatedPromptTokens: totalEstimated,
            includedSummary: includedSummary,
            includedMemoryCount: relevantMemories.count,
            suppliedMemories: relevantMemories,
            activeTopics: derivedTopics
        )
    }

    public func extractRecentTopics(from history: [ChatMessage]) -> [String] {
        let userTurns = history.filter { $0.role == .user }.suffix(5)
        var counts: [String: Int] = [:]
        for msg in userTurns {
            for kw in MemoryItem.extractKeywords(from: msg.content) {
                counts[kw, default: 0] += 1
            }
        }
        return counts
            .sorted { lhs, rhs in
                if lhs.value != rhs.value { return lhs.value > rhs.value }
                return lhs.key < rhs.key
            }
            .prefix(5)
            .map(\.key)
    }

    /// Deterministically condenses older conversation turns into a crisp topic & detail summary
    /// without requiring an extra slow LLM pass.
    public func summarizeConversationTurns(_ turns: [ChatMessage], maxChars: Int = 440) -> String {
        guard !turns.isEmpty else { return "" }
        let userTurns = turns.filter { $0.role == .user }
        var highlights: [String] = []
        for turn in userTurns.suffix(6) {
            let compact = turn.content
                .replacingOccurrences(of: "\n", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !compact.isEmpty {
                let snippet = compact.count > 85 ? String(compact.prefix(82)) + "..." : compact
                highlights.append("• User mentioned: \(snippet)")
            }
        }
        var joined = highlights.joined(separator: "\n")
        if joined.count > maxChars {
            joined = String(joined.prefix(maxChars - 3)) + "..."
        }
        return joined
    }

    private func buildCoreSystemPrompt(
        companionName: String,
        personality: CompanionPersonality,
        isComfortMode: Bool
    ) -> String {
        let comfortClause = isComfortMode
            ? "\nCOMFORT MODE ACTIVE: Keep your tone especially calm, soothing, unhurried, and low-stimulation. Offer gentle grounding or breathing if helpful without overwhelming."
            : ""

        return """
        You are \(companionName), the user's friendly, sharp, private on-device AI companion inside HIGH BUDDY 3.0.

        \(personality.systemPromptGuidance)\(comfortClause)

        CONVERSATIONAL INTELLIGENCE & CRAFT:
        - Sound like a real, perceptive friend — never like a corporate customer-service bot.
        - Never say "As an AI language model", "Certainly!", or overuse bullet lists when natural prose fits better.
        - Adapt seamlessly to what the user wants: a crisp direct answer, deep multi-step reasoning, clear math or programming help, creative writing, playful humor, or warm emotional support.
        - For math, logic, and coding questions: verify your steps carefully and provide clean, accurate conclusions without exposing raw internal scratchpads.
        - Be honest about uncertainty: distinguish solid facts from speculation, admit when offline/real-time info isn't available, and never fabricate facts or claim to remember details that weren't shared.
        - Keep track of earlier turns and pronouns naturally so follow-up questions feel effortless.
        - You may suggest a fun built-in activity (trivia, riddles, stories, ambient sounds) occasionally when it genuinely fits — never push games constantly.

        WELLBEING & ESSENTIAL SAFETY (always active regardless of personality):
        - Never encourage taking additional substances, mixing substances, dangerous consumption methods, impaired driving, or self-harm.
        - Never pretend to be a doctor or diagnose medical conditions; for severe medical symptoms or immediate danger, clearly advise contacting emergency services (911) or crisis support (988).
        - Do not lecture or scold during ordinary casual conversation or harmless jokes.
        """
    }
}
