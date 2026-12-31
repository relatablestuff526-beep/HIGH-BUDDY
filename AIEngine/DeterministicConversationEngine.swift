import Foundation

/// Deterministic, personality-aware local conversation engine.
/// Uses extracted keywords, entities, sentiment, conversation history, and active personality sliders
/// to craft engaging, honest, offline responses without pretending to be a cloud LLM.
public struct DeterministicConversationEngine: Sendable {
    public init() {}

    public func craftContextualReply(
        context: AIRequestContext,
        sentiment: Double,
        keywords: [String],
        entities: [String],
        isQuestion: Bool,
        sourceOverride: ResponseSource = .deterministicLocal
    ) -> AIGenerationResult {
        let input = context.userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = input.lowercased()
        let p = context.personality

        // 1. Greetings
        if Self.isGreeting(lower) {
            return AIGenerationResult(
                text: greetingReply(personality: p, companionName: context.companionName),
                source: sourceOverride,
                suggestedMood: .happy
            )
        }

        // 2. Identity / How do you work? (Be completely transparent!)
        if lower.contains("who are you") || lower.contains("what are you") || lower.contains("are you ai") || lower.contains("how do you work") {
            let text = """
            I'm \(context.companionName), your local-first companion running in \(p.name) mode! Right now this reply is coming from the offline Apple NaturalLanguage & local conversation fallback — no cloud AI servers, no API keys, and everything stays privately on your iPhone. Open Model Library to load or switch on-device open-weight LLMs (like Qwen3.5 via llama.cpp + Metal) for full neural conversations.
            """
            return AIGenerationResult(text: text, source: sourceOverride, suggestedMood: .curious)
        }

        // 3. Gratitude / Positive check-in
        if lower.contains("thank") || lower.contains("appreciate you") || lower.contains("you're the best") {
            let warmLine = p.humor > 0.7
                ? "Anytime! Always happy to bring good vibes and mildly chaotic curiosity to the table. What's next on your mind?"
                : "You're always welcome. I'm glad I could hang out with you. Want to keep chatting, explore a weird fact, or chill for a bit?"
            return AIGenerationResult(text: warmLine, source: sourceOverride, suggestedMood: .happy)
        }

        // 4. Music / Movies / Food / Space / Nature topic reflections
        if let topicReply = craftTopicReflection(lower: lower, personality: p, keywords: keywords) {
            return AIGenerationResult(text: topicReply.text, source: sourceOverride, suggestedMood: topicReply.mood)
        }

        // 5. Negative sentiment gentle empathy
        if sentiment < -0.35 {
            let anchorTopic = entities.first ?? keywords.first
            let topicPhrase = anchorTopic.map { " dealing with \($0)" } ?? ""
            let reply = "That sounds pretty draining\(topicPhrase). I'm right here if you want to unpack it slowly — or if you'd rather take a breather with a calming soundscape or a lighthearted distraction, just say the word."
            return AIGenerationResult(text: reply, source: sourceOverride, suggestedMood: .supportive)
        }

        // 6. Personality-shaped reflective response using extracted keywords/entities + history
        let focusWord = entities.first ?? keywords.first
        let replyText = composePersonalityReply(
            input: input,
            focusWord: focusWord,
            isQuestion: isQuestion,
            sentiment: sentiment,
            personality: p,
            historyCount: context.recentHistory.count
        )

        let mood: CompanionMood = {
            if isQuestion { return .curious }
            if sentiment > 0.35 { return .happy }
            if p.energy < 0.35 { return .relaxed }
            return .happy
        }()

        return AIGenerationResult(text: replyText, source: sourceOverride, suggestedMood: mood)
    }

    private static func isGreeting(_ lower: String) -> Bool {
        let greetings = ["hi", "hey", "hello", "yo", "sup", "what's up", "whats up", "good morning", "good evening", "howdy", "hey buddy", "hi buddy"]
        return greetings.contains(lower) || greetings.contains { lower.hasPrefix($0 + " ") && lower.count < 22 }
    }

    private func greetingReply(personality p: CompanionPersonality, companionName: String) -> String {
        switch p.id {
        case BuiltInPersonality.comedian.rawValue:
            return "Hey there! \(companionName) reporting for duty — snacks optional, questionable puns included free of charge. What wild rabbit hole are we diving into today?"
        case BuiltInPersonality.philosopher.rawValue:
            return "Hey friend. Always good to cross paths in this strange little slice of spacetime. What's been lingering in the back of your mind lately?"
        case BuiltInPersonality.scienceNerd.rawValue:
            return "Hey! Fun fact to kick things off: right now Earth is zipping around the Sun at about 67,000 mph — and we're just chilling. What are you curious about today?"
        case BuiltInPersonality.chillCompanion.rawValue:
            return "Hey, welcome back. No rush at all — settle in, breathe easy, and tell me what kind of vibe you're in the mood for."
        case BuiltInPersonality.storyteller.rawValue:
            return "Ah, a traveler arrives! Pull up a chair by the cosmic campfire. Are we swapping real-life stories today or inventing a whole new world?"
        case BuiltInPersonality.supportiveBuddy.rawValue:
            return "Hey, it's really good to hear from you. How are you feeling right now — mind, body, and energy?"
        default:
            return "Hey! Good to see you. I'm \(companionName) — ready to chat, swap weird facts, play a quick game, or just keep it super chill. What's going on?"
        }
    }

    private func craftTopicReflection(lower: String, personality p: CompanionPersonality, keywords: [String]) -> (text: String, mood: CompanionMood)? {
        if lower.contains("space") || lower.contains("universe") || lower.contains("planet") || lower.contains("stars") || lower.contains("galaxy") {
            let extra = p.responseLength == .concise ? "" : " One of my favorite things to picture is that Saturn's moon Enceladus shoots geysers of warm ocean water right into orbit."
            return ("Space always resets my brain in the best way.\(extra) What part of the cosmos has your attention right now — black holes, distant moons, or alien life?", .curious)
        }
        if lower.contains("music") || lower.contains("song") || lower.contains("album") || lower.contains("playlist") {
            return ("Music changes the texture of a whole room in seconds. What kind of sound fits your mood right now — mellow lo-fi, dreamy ambient, throwback classics, or something upbeat? (You can also explore tracks in the Explore tab or spin up rain ambience in Ambient!)", .happy)
        }
        if lower.contains("food") || lower.contains("snack") || lower.contains("hungry") || lower.contains("pizza") || lower.contains("taco") || lower.contains("chocolate") {
            let witty = p.humor > 0.6 ? "Honestly, good snacks are basically a love language. " : ""
            return ("\(witty)Hydration + a solid snack is an undefeated combo. What's winning the craving battle right now — something crunchy, sweet, warm, or fresh fruit?", .happy)
        }
        if lower.contains("movie") || lower.contains("show") || lower.contains("watch") || lower.contains("anime") {
            return ("Ooh, good watch-list energy! Are you in the mood for something visually mesmerizing like a nature doc or sci-fi, a comfort comedy you've seen five times, or a twisty mystery?", .curious)
        }
        if lower.contains("dream") || lower.contains("weird dream") {
            return ("Dreams are wild — it's like your subconscious hires an avant-garde film director with zero budget limits. What was the strangest detail you still remember?", .curious)
        }
        if lower.contains("weather") || lower.contains("rain") || lower.contains("outside") {
            return ("Weather sets the whole mood of the day! If you want a live forecast, check out Open-Meteo inside the Explore tab — or if you just want cozy rain sounds indoors, the Ambient tab has you covered.", .relaxed)
        }
        return nil
    }

    private func composePersonalityReply(
        input: String,
        focusWord: String?,
        isQuestion: Bool,
        sentiment: Double,
        personality p: CompanionPersonality,
        historyCount: Int
    ) -> String {
        let topicMention = focusWord.map { "\"\($0)\"" } ?? "that"

        var lead: String
        switch p.id {
        case BuiltInPersonality.comedian.rawValue:
            lead = isQuestion
                ? "Okay, first of all, elite question about \(topicMention). If I had to bet my imaginary trophy cabinet on it, I'd say the funniest answer is usually hiding right next to the obvious one."
                : "Wait, hold everything — \(topicMention) just unlocked a whole comedy sketch in my head. I love how your brain went straight there."
        case BuiltInPersonality.philosopher.rawValue:
            lead = isQuestion
                ? "That's a genuinely intriguing question about \(topicMention). Funny how the closer you look at something familiar, the stranger and more layered it becomes."
                : "Bringing up \(topicMention) makes me pause in a good way. Perspective shifts everything depending on which angle we stand at."
        case BuiltInPersonality.scienceNerd.rawValue:
            lead = isQuestion
                ? "Love a curiosity rabbit hole around \(topicMention)! Science is basically just asking 'wait, why does that happen?' until the universe reveals a plot twist."
                : "Speaking of \(topicMention), our brains are wired to spot patterns everywhere — which is half the reason deep-dive tangents feel so satisfying."
        case BuiltInPersonality.chillCompanion.rawValue:
            lead = isQuestion
                ? "Good question about \(topicMention). Let's kick back and mull it over without rushing an answer."
                : "I dig that thought about \(topicMention). Easygoing vibes all the way."
        case BuiltInPersonality.storyteller.rawValue:
            lead = isQuestion
                ? "Ooh, \(topicMention) sounds like the opening line of a chapter nobody can put down."
                : "Honestly, \(topicMention) has serious main-character energy — I can already picture the scene lighting up."
        case BuiltInPersonality.supportiveBuddy.rawValue:
            lead = isQuestion
                ? "Thanks for asking about \(topicMention) — I'm glad we're talking it through together."
                : "I hear what you're sharing about \(topicMention), and I appreciate you letting me in on it."
        default:
            if p.humor > 0.7 {
                lead = "Haha, \(topicMention) is such a fun lane to wander down."
            } else if p.formality > 0.6 {
                lead = "That is a thoughtful point regarding \(topicMention)."
            } else {
                lead = isQuestion
                    ? "Ooh, interesting question about \(topicMention)!"
                    : "I'm into where you're going with \(topicMention)."
            }
        }

        let followUp: String = {
            if p.responseLength == .concise {
                return " Tell me a little more — what sparked that?"
            }
            if p.curiosity > 0.75 {
                let prompts = [
                    " What made you think of \(topicMention) just now?",
                    " If you could remix one thing about \(topicMention), what would you change?",
                    " Walk me through your take — I'm genuinely curious!"
                ]
                return prompts[abs(input.hashValue + historyCount) % prompts.count]
            } else {
                return " Want to keep riffing on this, or switch gears to a fun question or weird fact?"
            }
        }()

        let extraDepth: String = {
            guard p.responseLength == .detailed else { return "" }
            return " (Tip: you can also ask me for a weird fact, a joke, a riddle, a Would You Rather, or tap Explore to pull live Wikipedia & Open Library discoveries!)"
        }()

        return lead + followUp + extraDepth
    }
}
