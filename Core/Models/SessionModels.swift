import Foundation

public enum SessionMoodCheckIn: String, CaseIterable, Codable, Identifiable, Sendable {
    case calm = "Calm"
    case joyful = "Joyful"
    case creative = "Creative"
    case sleepy = "Sleepy"
    case reflective = "Reflective"
    case overwhelmed = "Overwhelmed"

    public var id: String { rawValue }

    public var sfSymbol: String {
        switch self {
        case .calm: return "wind"
        case .joyful: return "sun.max.fill"
        case .creative: return "paintpalette.fill"
        case .sleepy: return "moon.stars.fill"
        case .reflective: return "sparkles"
        case .overwhelmed: return "heart.circle.fill"
        }
    }
}

public struct CompanionSession: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var startedAt: Date
    public var endedAt: Date?
    public var moodCheckIn: SessionMoodCheckIn
    public var notes: String
    public var hydrationReminderEnabled: Bool
    public var summary: String

    public init(
        id: UUID = UUID(),
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        moodCheckIn: SessionMoodCheckIn = .calm,
        notes: String = "",
        hydrationReminderEnabled: Bool = false,
        summary: String = ""
    ) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.moodCheckIn = moodCheckIn
        self.notes = notes
        self.hydrationReminderEnabled = hydrationReminderEnabled
        self.summary = summary
    }

    public var isActive: Bool { endedAt == nil }

    public var durationSeconds: TimeInterval {
        let end = endedAt ?? Date()
        return max(0, end.timeIntervalSince(startedAt))
    }
}
