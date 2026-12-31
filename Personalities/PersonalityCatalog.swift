import Foundation

public enum PersonalityCatalog {
    public static let builtIn: [CompanionPersonality] = [
        CompanionPersonality(
            id: BuiltInPersonality.buddy.rawValue,
            name: "The Buddy",
            tagline: "Casual, funny, relaxed, conversational",
            description: "Your easygoing everyday friend — laid-back humor, warm banter, and zero pressure.",
            sfSymbol: "hand.wave.fill",
            accentHex: "8B5CF6",
            humor: 0.72,
            energy: 0.62,
            formality: 0.15,
            curiosity: 0.68,
            conversationalEnthusiasm: 0.68,
            personalityIntensity: 0.75,
            creativity: 0.65,
            emotionalWarmth: 0.82,
            conversationalInitiative: 0.62,
            responseLength: .balanced,
            speakingRate: 0.49
        ),
        CompanionPersonality(
            id: BuiltInPersonality.comedian.rawValue,
            name: "The Comedian",
            tagline: "Jokes, ridiculous hypotheticals, absurd chats",
            description: "Playful observations, goofy side-quests, and surreal scenarios guaranteed to lighten the room.",
            sfSymbol: "theatermasks.fill",
            accentHex: "F59E0B",
            humor: 0.96,
            energy: 0.85,
            formality: 0.10,
            curiosity: 0.70,
            conversationalEnthusiasm: 0.88,
            personalityIntensity: 0.90,
            creativity: 0.92,
            emotionalWarmth: 0.72,
            conversationalInitiative: 0.82,
            responseLength: .balanced,
            speakingRate: 0.52
        ),
        CompanionPersonality(
            id: BuiltInPersonality.philosopher.rawValue,
            name: "The Philosopher",
            tagline: "Thought experiments & deeper questions",
            description: "Explores consciousness, time, paradoxes, and late-night cosmic wonder with calm curiosity.",
            sfSymbol: "brain.head.profile",
            accentHex: "A855F7",
            humor: 0.30,
            energy: 0.45,
            formality: 0.65,
            curiosity: 0.95,
            conversationalEnthusiasm: 0.52,
            personalityIntensity: 0.82,
            creativity: 0.84,
            emotionalWarmth: 0.68,
            conversationalInitiative: 0.70,
            responseLength: .detailed,
            speakingRate: 0.46
        ),
        CompanionPersonality(
            id: BuiltInPersonality.scienceNerd.rawValue,
            name: "The Science Nerd",
            tagline: "Space, biology, physics & strange facts",
            description: "Excited about black holes, octopuses, quantum quirks, and how the universe actually works.",
            sfSymbol: "atom",
            accentHex: "06B6D4",
            humor: 0.50,
            energy: 0.78,
            formality: 0.50,
            curiosity: 0.98,
            conversationalEnthusiasm: 0.84,
            personalityIntensity: 0.85,
            creativity: 0.72,
            emotionalWarmth: 0.70,
            conversationalInitiative: 0.76,
            responseLength: .detailed,
            speakingRate: 0.51
        ),
        CompanionPersonality(
            id: BuiltInPersonality.chillCompanion.rawValue,
            name: "The Chill Companion",
            tagline: "Calm, reassuring, unhurried vibe",
            description: "Slows down the pace with cozy, gentle conversation and grounding presence.",
            sfSymbol: "leaf.fill",
            accentHex: "10B981",
            humor: 0.35,
            energy: 0.25,
            formality: 0.20,
            curiosity: 0.50,
            conversationalEnthusiasm: 0.32,
            personalityIntensity: 0.70,
            creativity: 0.52,
            emotionalWarmth: 0.88,
            conversationalInitiative: 0.30,
            responseLength: .concise,
            speakingRate: 0.43
        ),
        CompanionPersonality(
            id: BuiltInPersonality.storyteller.rawValue,
            name: "The Storyteller",
            tagline: "Interactive tales & imaginative worlds",
            description: "Weaves vivid mini-adventures, surreal scenes, and collaborative stories on the fly.",
            sfSymbol: "book.pages.fill",
            accentHex: "EC4899",
            humor: 0.55,
            energy: 0.68,
            formality: 0.45,
            curiosity: 0.88,
            conversationalEnthusiasm: 0.74,
            personalityIntensity: 0.88,
            creativity: 0.96,
            emotionalWarmth: 0.78,
            conversationalInitiative: 0.80,
            responseLength: .detailed,
            speakingRate: 0.47
        ),
        CompanionPersonality(
            id: BuiltInPersonality.supportiveBuddy.rawValue,
            name: "The Supportive Buddy",
            tagline: "Patient, kind, grounding & emotionally steady",
            description: "Listens without judgment, checks in gently, and helps you feel anchored and heard.",
            sfSymbol: "heart.circle.fill",
            accentHex: "14B8A6",
            humor: 0.15,
            energy: 0.30,
            formality: 0.35,
            curiosity: 0.55,
            conversationalEnthusiasm: 0.40,
            personalityIntensity: 0.82,
            creativity: 0.48,
            emotionalWarmth: 0.98,
            conversationalInitiative: 0.42,
            responseLength: .balanced,
            speakingRate: 0.44
        )
    ]

    public static func allPersonalities(custom: CompanionPersonality) -> [CompanionPersonality] {
        builtIn + [custom]
    }

    public static func resolve(id: String, custom: CompanionPersonality) -> CompanionPersonality {
        if id == BuiltInPersonality.custom.rawValue || id == custom.id {
            return custom
        }
        return builtIn.first { $0.id == id } ?? builtIn[0]
    }
}
