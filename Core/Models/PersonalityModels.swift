import Foundation

public enum BuiltInPersonality: String, CaseIterable, Codable, Identifiable, Sendable {
    case buddy
    case comedian
    case philosopher
    case scienceNerd
    case chillCompanion
    case storyteller
    case supportiveBuddy
    case custom

    public var id: String { rawValue }
}

public enum ResponseLengthPreference: String, CaseIterable, Codable, Identifiable, Sendable {
    case concise
    case balanced
    case detailed

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .concise: return "Short & Snappy"
        case .balanced: return "Balanced"
        case .detailed: return "Deep & Expressive"
        }
    }
}

public struct CompanionPersonality: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public var name: String
    public var tagline: String
    public var description: String
    public var sfSymbol: String
    public var accentHex: String
    public var humor: Double                     // 0.0 ... 1.0
    public var energy: Double                    // 0.0 ... 1.0
    public var formality: Double                 // 0.0 ... 1.0
    public var curiosity: Double                 // 0.0 ... 1.0
    public var conversationalEnthusiasm: Double  // 0.0 ... 1.0
    public var personalityIntensity: Double      // 0.0 ... 1.0
    public var creativity: Double                // 0.0 ... 1.0
    public var emotionalWarmth: Double           // 0.0 ... 1.0
    public var conversationalInitiative: Double  // 0.0 ... 1.0
    public var responseLength: ResponseLengthPreference
    public var preferredVoiceIdentifier: String?
    public var speakingRate: Float               // 0.35 ... 0.65
    public var isCustom: Bool

    public init(
        id: String,
        name: String,
        tagline: String,
        description: String,
        sfSymbol: String,
        accentHex: String,
        humor: Double,
        energy: Double,
        formality: Double,
        curiosity: Double,
        conversationalEnthusiasm: Double = 0.62,
        personalityIntensity: Double = 0.78,
        creativity: Double = 0.65,
        emotionalWarmth: Double = 0.75,
        conversationalInitiative: Double = 0.60,
        responseLength: ResponseLengthPreference = .balanced,
        preferredVoiceIdentifier: String? = nil,
        speakingRate: Float = 0.49,
        isCustom: Bool = false
    ) {
        self.id = id
        self.name = name
        self.tagline = tagline
        self.description = description
        self.sfSymbol = sfSymbol
        self.accentHex = accentHex
        self.humor = min(max(humor, 0), 1)
        self.energy = min(max(energy, 0), 1)
        self.formality = min(max(formality, 0), 1)
        self.curiosity = min(max(curiosity, 0), 1)
        self.conversationalEnthusiasm = min(max(conversationalEnthusiasm, 0), 1)
        self.personalityIntensity = min(max(personalityIntensity, 0), 1)
        self.creativity = min(max(creativity, 0), 1)
        self.emotionalWarmth = min(max(emotionalWarmth, 0), 1)
        self.conversationalInitiative = min(max(conversationalInitiative, 0), 1)
        self.responseLength = responseLength
        self.preferredVoiceIdentifier = preferredVoiceIdentifier
        self.speakingRate = min(max(speakingRate, 0.35), 0.65)
        self.isCustom = isCustom
    }

    enum CodingKeys: String, CodingKey {
        case id, name, tagline, description, sfSymbol, accentHex
        case humor, energy, formality, curiosity
        case conversationalEnthusiasm, personalityIntensity
        case creativity, emotionalWarmth, conversationalInitiative
        case responseLength, preferredVoiceIdentifier, speakingRate, isCustom
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        tagline = try c.decode(String.self, forKey: .tagline)
        description = try c.decode(String.self, forKey: .description)
        sfSymbol = try c.decode(String.self, forKey: .sfSymbol)
        accentHex = try c.decode(String.self, forKey: .accentHex)
        humor = min(max(try c.decode(Double.self, forKey: .humor), 0), 1)
        energy = min(max(try c.decode(Double.self, forKey: .energy), 0), 1)
        formality = min(max(try c.decode(Double.self, forKey: .formality), 0), 1)
        curiosity = min(max(try c.decode(Double.self, forKey: .curiosity), 0), 1)
        conversationalEnthusiasm = min(max(try c.decodeIfPresent(Double.self, forKey: .conversationalEnthusiasm) ?? 0.62, 0), 1)
        personalityIntensity = min(max(try c.decodeIfPresent(Double.self, forKey: .personalityIntensity) ?? 0.78, 0), 1)
        creativity = min(max(try c.decodeIfPresent(Double.self, forKey: .creativity) ?? 0.65, 0), 1)
        emotionalWarmth = min(max(try c.decodeIfPresent(Double.self, forKey: .emotionalWarmth) ?? 0.75, 0), 1)
        conversationalInitiative = min(max(try c.decodeIfPresent(Double.self, forKey: .conversationalInitiative) ?? 0.60, 0), 1)
        responseLength = try c.decodeIfPresent(ResponseLengthPreference.self, forKey: .responseLength) ?? .balanced
        preferredVoiceIdentifier = try c.decodeIfPresent(String.self, forKey: .preferredVoiceIdentifier)
        speakingRate = min(max(try c.decodeIfPresent(Float.self, forKey: .speakingRate) ?? 0.49, 0.35), 0.65)
        isCustom = try c.decodeIfPresent(Bool.self, forKey: .isCustom) ?? false
    }

    /// Compact reminder injected during long conversations (12+ turns) so persona voice stays consistent.
    public var consistencyAnchor: String {
        "Stay true to your \(name) voice: \(tagline) (warmth \(Int(emotionalWarmth * 100))%, humor \(Int(humor * 100))%, creativity \(Int(creativity * 100))%, initiative \(Int(conversationalInitiative * 100))%)."
    }

    /// Distinct behavioral system instructions shaping how the local LLM thinks, structures replies,
    /// transitions topics, and interacts — not just surface vocabulary swaps.
    public var systemPromptGuidance: String {
        let behavioralArchetype: String = {
            switch id {
            case BuiltInPersonality.comedian.rawValue:
                return "ARCHETYPE — THE COMEDIAN: Spot the absurd angle in everyday things. Riff with clever timing, unexpected comparisons, and playful banter. Keep punchlines tight rather than over-explaining jokes. Drop the comedy immediately if the user turns serious."
            case BuiltInPersonality.philosopher.rawValue:
                return "ARCHETYPE — THE PHILOSOPHER: Unpack assumptions gently, explore paradoxes and thought experiments, and offer fresh perspectives without sounding pretentious. Invite reflection through a single crisp perspective shift."
            case BuiltInPersonality.scienceNerd.rawValue:
                return "ARCHETYPE — THE SCIENCE NERD: Connect topics to real physics, biology, astronomy, and how the world actually works. Explain complex mechanisms intuitively with vivid mental models. Distinguish proven science from open hypotheses."
            case BuiltInPersonality.chillCompanion.rawValue:
                return "ARCHETYPE — THE CHILL COMPANION: Keep the pace unhurried, low-pressure, and soothing. Short, warm responses with calm conversational flow. Never overwhelm with walls of text or rapid-fire questions."
            case BuiltInPersonality.storyteller.rawValue:
                return "ARCHETYPE — THE STORYTELLER: Paint vivid sensory moments, build imaginative scenes, and collaborate interactively when spinning stories. Balance atmosphere with brisk narrative momentum."
            case BuiltInPersonality.supportiveBuddy.rawValue:
                return "ARCHETYPE — THE SUPPORTIVE BUDDY: Lead with genuine empathy and active listening. Validate feelings without lecturing, fixing prematurely, or using clinical jargon. Stay steady, warm, and grounding."
            case BuiltInPersonality.custom.rawValue:
                return "ARCHETYPE — CUSTOM (\(name)): Adapt closely to the user's custom trait mix below while sounding completely natural and human."
            default:
                return "ARCHETYPE — THE BUDDY: Easygoing, witty, relatable friend. Natural conversational bounce, warm humor when it fits, honest opinions, and genuine curiosity without trying too hard."
            }
        }()

        let lengthDesc: String = {
            switch responseLength {
            case .concise: return "Keep replies crisp and punchy (typically 1–3 sentences unless a multi-step question requires more)."
            case .balanced: return "Use natural conversational pacing (typically 2–5 sentences, expanding smoothly for technical or multi-step questions)."
            case .detailed: return "Explore ideas richly with nuance and vivid examples while staying engaging and readable."
            }
        }()

        let initiativeDesc: String = {
            if conversationalInitiative > 0.72 {
                return "Actively riff forward with a sharp follow-up angle or fresh idea when natural."
            } else if conversationalInitiative < 0.35 {
                return "Follow the user's lead calmly; avoid pushing extra questions when they just want to relax."
            } else {
                return "Offer an occasional natural follow-up only when it genuinely fits the flow."
            }
        }()

        let toneDesc = formality > 0.65 ? "articulate and composed" : (formality > 0.35 ? "conversational and thoughtful" : "relaxed, colloquial, and approachable")
        let humorDesc = humor > 0.75 ? "playfully witty" : (humor > 0.35 ? "lightly humorous when fitting" : "sincere and grounded")
        let warmthDesc = emotionalWarmth > 0.75 ? "genuinely warm and encouraging" : (emotionalWarmth > 0.40 ? "friendly and steady" : "cool-headed and matter-of-fact")

        return """
        Active Personality: \(name) — \(tagline).
        \(behavioralArchetype)
        Trait calibration (intensity \(Int(personalityIntensity * 100))%): Tone is \(toneDesc), \(humorDesc), \(warmthDesc). Energy \(Int(energy * 100))%, enthusiasm \(Int(conversationalEnthusiasm * 100))%, creativity \(Int(creativity * 100))%, curiosity \(Int(curiosity * 100))%.
        Initiative: \(initiativeDesc)
        Verbosity: \(lengthDesc)
        """
    }
}
