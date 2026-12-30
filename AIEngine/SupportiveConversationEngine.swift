import Foundation

/// Dedicated supportive conversation engine for calm, kind, nonjudgmental, and grounding replies.
public struct SupportiveConversationEngine: Sendable {
    public init() {}

    public func generateSupportiveReply(for input: String, companionName: String, isComfortMode: Bool) -> AIGenerationResult {
        let lower = input.lowercased()

        if lower.contains("lonely") || lower.contains("alone") || lower.contains("isolated") {
            return AIGenerationResult(
                text: "Feeling lonely can feel weirdly heavy, especially when the room gets quiet. I'm right here with you. Do you want to just talk about what's on your mind, listen to some rain sounds together, or swap a couple of cozy stories?",
                source: .supportiveEngine,
                suggestedMood: .supportive
            )
        }

        if lower.contains("tired") || lower.contains("sleep") || lower.contains("insomnia") || lower.contains("exhausted") {
            return AIGenerationResult(
                text: "It sounds like your mind or body could use a gentle wind-down. No need to solve anything tonight — maybe dim the screen, let your shoulders drop, and take three slow exhales. If you want, Bedtime Mode in Comfort can keep things super quiet and slow.",
                source: .supportiveEngine,
                suggestedMood: .sleeping
            )
        }

        if lower.contains("sad") || lower.contains("down") || lower.contains("upset") || lower.contains("cry") || lower.contains("rough day") || lower.contains("bad day") {
            return AIGenerationResult(
                text: "I'm sorry today has felt heavy. You don't have to force a good mood or pretend it's fine — I'm glad you're sharing it with me. Want to vent about what happened, or would a gentle distraction feel kinder right now?",
                source: .supportiveEngine,
                suggestedMood: .supportive
            )
        }

        if lower.contains("breathe") || lower.contains("breathing") || lower.contains("ground") || isComfortMode {
            return AIGenerationResult(
                text: "Let's take one unhurried breath together: in through your nose for 4, softly pause for 4, and out for 6. Feel the weight of your feet or hands resting against something solid. You're safe in this moment, and there's zero rush.",
                source: .supportiveEngine,
                suggestedMood: .relaxed
            )
        }

        return AIGenerationResult(
            text: "I hear you. Whatever is swirling around right now, we can take it one small beat at a time — no judgment, no pressure. Tell me what feels most helpful right now: talking it through, grounding together, or just hanging out quietly?",
            source: .supportiveEngine,
            suggestedMood: .supportive
        )
    }
}
