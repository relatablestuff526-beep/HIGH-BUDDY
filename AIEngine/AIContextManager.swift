import Foundation

/// Builds intelligent, token-budgeted prompt contexts for local LLMs:
/// - Preserves topic continuity & follow-up references across recent turns
/// - Automatically condenses older turns into a compact rolling summary to prevent KV-cache overflow
/// - Injects ONLY relevance-scored persistent & session memories
/// - Composes distinct behavioral personality instructions + independent emergency safety boundaries
public struct AIContextManager: Sendable {
    public init() {}

    public struct AssembledPrompt: Sendable {
        public let systemPrompt: String
        public let messages: [(role: String, content: String)]
        public let estimatedPromptTokens: Int
        public let includedSummary: Bool
        public let includedMemoryCount: Int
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
        summarizeOlderTurns: Bool = true
    ) -> AssembledPrompt {
        let promptTokenBudget = max(512, contextLength - maxResponseTokens - 128)

        // 1. Core behavioral system prompt (personality + conversational craftsmanship + independent safety rules)
        var systemParts: [String] = []
        systemParts.append(buildCoreSystemPrompt(
            companionName: companionName,
            personality: personality,
            isComfortMode: isComfortMode
        ))

        // 2. Relevant user-approved persistent & session memories
        if !relevantMemories.isEmpty {
            let memLines = relevantMemories.map { item in
                let prefix = item.layer == .session ? "[This session]" : "[Remembered preference]"
                return "- \(prefix) \(item.content)"
            }.joined(separator: "\n")
            systemParts.append("Relevant context about the user (use naturally only if helpful, never recite awkwardly):\n\(memLines)")
        }

        // 3. Filter prior turns (exclude empty/duplicate trailing user message)
        let priorTurns = history.filter { $0.role == .user || $0.role == .assistant }
        let systemBase = systemParts.joined(separator: "\n\n")
        let baseTokens = estimateTokens(systemBase) + estimateTokens(userMessage) + 48

        // 4. Sliding window: keep most recent turns verbatim within budget; summarize older turns if overflowing
        var keptRecent: [ChatMessage] = []
        var usedTokens = baseTokens
        var splitIndex = priorTurns.count

        for idx in stride(from: priorTurns.count - 1, through: 0, by: -1) {
            let msg = priorTurns[idx]
            let msgTokens = estimateTokens(msg.content) + 12
            if usedTokens + msgTokens > Int(Double(promptTokenBudget) * 0.82) && keptRecent.count >= 2 {
                break
            }
            keptRecent.insert(msg, at: 0)
            usedTokens += msgTokens
            splitIndex = idx
        }

        var includedSummary = false
        if summarizeOlderTurns && splitIndex > 0 {
            let olderSlice = Array(priorTurns[0..<splitIndex])
            let summary = summarizeConversationTurns(olderSlice, maxChars: 420)
            if !summary.isEmpty {
                systemParts.append("Earlier in this conversation:\n\(summary)")
                includedSummary = true
            }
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
            includedMemoryCount: relevantMemories.count
        )
    }

    /// Deterministically condenses older conversation turns into a crisp topic & detail summary
    /// without requiring an extra slow LLM pass.
    public func summarizeConversationTurns(_ turns: [ChatMessage], maxChars: Int = 420) -> String {
        guard !turns.isEmpty else { return "" }
        let userPoints = turns
            .filter { $0.role == .user }
            .map { turn -> String in
                let compact = turn.content
                    .replacingOccurrences(of: "\n", with: " ")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                return compact.count > 95 ? String(compact.prefix(92)) + "..." : compact
            }

        guard !userPoints.isEmpty else { return "" }
        let selected = userPoints.suffix(4)
        var summary = "User previously brought up: " + selected.joined(separator: "; ")
        if summary.count > maxChars {
            summary = String(summary.prefix(maxChars - 3)) + "..."
        }
        return summary
    }

    private func buildCoreSystemPrompt(
        companionName: String,
        personality: CompanionPersonality,
        isComfortMode: Bool
    ) -> String {
        let comfortOverride = isComfortMode
            ? "\nCOMFORT MODE ACTIVE: Keep your tone unhurried, warm, soft, and grounding. Use short, gentle paragraphs."
            : ""

        return """
        You are \(companionName), the user's private on-device companion inside HIGH BUDDY.
        \(personality.systemPromptGuidance)\(comfortOverride)

        CONVERSATION PRINCIPLES:
        - Talk like a genuine, perceptive friend — NOT a customer-service bot. Never say "As an AI..." or "Certainly! I'd be happy to help with that."
        - Match the user's intent naturally: quick answers stay crisp, deeper questions get clear reasoning, casual banter stays lively, emotional moments stay warm and present.
        - Avoid constant bullet lists, repetitive greetings, or tacking unnecessary questions onto every reply.
        - Vary your sentence rhythm and phrasing. Remember earlier details in this thread and answer follow-up questions directly.
        - Reason carefully on multi-step questions and share clear, concise conclusions without exposing internal scratchpad or hidden thinking.
        - Be honest about uncertainty. Never invent facts, statistics, or citations; distinguish facts from speculation.

        INDEPENDENT SAFETY BOUNDARIES (never overridden by personality):
        - Never encourage dangerous substance consumption, mixing substances, self-harm, suicide, or impaired driving.
        - Never claim to be a doctor or diagnose medical conditions; if someone describes an active medical emergency, advise immediate emergency medical care clearly.
        - Keep ordinary conversation, harmless jokes, and creative banter relaxed and unrestricted.
        """
    }
}
