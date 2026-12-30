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
    public var humor: Double            // 0.0 ... 1.0
    public var energy: Double           // 0.0 ... 1.0
    public var formality: Double        // 0.0 ... 1.0
    public var curiosity: Double        // 0.0 ... 1.0
    public var responseLength: ResponseLengthPreference
    public var preferredVoiceIdentifier: String?
    public var speakingRate: Float      // 0.35 ... 0.65 (AVSpeechUtteranceDefaultSpeechRate ~ 0.5)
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
        self.responseLength = responseLength
        self.preferredVoiceIdentifier = preferredVoiceIdentifier
        self.speakingRate = min(max(speakingRate, 0.35), 0.65)
        self.isCustom = isCustom
    }

    public var systemPromptGuidance: String {
        let tone = formality > 0.6 ? "thoughtful and articulate" : "casual, warm, and approachable"
        let humorLevel = humor > 0.7 ? "playful with clever humor" : (humor > 0.3 ? "lightly witty when fitting" : "gentle and grounded")
        let lengthDesc: String = {
            switch responseLength {
            case .concise: return "Keep responses concise (1-3 sentences)."
            case .balanced: return "Keep responses conversational (2-4 sentences)."
            case .detailed: return "Offer rich, imaginative responses (4-6 sentences)."
            }
        }()
        return """
        You are HIGH BUDDY in "\(name)" mode (\(tagline)).
        Style: \(tone), \(humorLevel), curiosity \(Int(curiosity * 100))%, energy \(Int(energy * 100))%.
        \(lengthDesc)
        Safety rules: Never encourage substance consumption, taking more, mixing substances, impaired driving, or risky behavior. Never claim to be a medical professional. If the user sounds anxious, respond calmly and warmly.
        """
    }
}
