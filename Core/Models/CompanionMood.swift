import Foundation

/// Visual and emotional state for the animated HIGH BUDDY companion character.
public enum CompanionMood: String, CaseIterable, Codable, Identifiable, Sendable {
    case happy
    case curious
    case relaxed
    case thinking
    case talking
    case listening
    case supportive
    case sleeping

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .happy: return "Happy"
        case .curious: return "Curious"
        case .relaxed: return "Relaxed"
        case .thinking: return "Thinking"
        case .talking: return "Talking"
        case .listening: return "Listening"
        case .supportive: return "Supportive"
        case .sleeping: return "Sleeping"
        }
    }

    public var statusSubtitle: String {
        switch self {
        case .happy: return "Ready to hang out"
        case .curious: return "Wondering about something cool"
        case .relaxed: return "Keeping things chill"
        case .thinking: return "Putting thoughts together..."
        case .talking: return "Speaking with you"
        case .listening: return "Listening closely"
        case .supportive: return "Right here with you"
        case .sleeping: return "Resting softly"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .happy: return "sparkles"
        case .curious: return "eye"
        case .relaxed: return "leaf.fill"
        case .thinking: return "ellipsis.bubble"
        case .talking: return "waveform"
        case .listening: return "mic.fill"
        case .supportive: return "heart.fill"
        case .sleeping: return "moon.zzz.fill"
        }
    }
}
