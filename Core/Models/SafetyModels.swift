import Foundation

public enum SafetySeverityTier: String, Codable, Equatable, Comparable, Sendable {
    case none
    case anxietyOrOverwhelm
    case riskyBehaviorOrSubstancePrompt
    case severeMedicalOrCrisis

    private var rank: Int {
        switch self {
        case .none: return 0
        case .anxietyOrOverwhelm: return 1
        case .riskyBehaviorOrSubstancePrompt: return 2
        case .severeMedicalOrCrisis: return 3
        }
    }

    public static func < (lhs: SafetySeverityTier, rhs: SafetySeverityTier) -> Bool {
        lhs.rank < rhs.rank
    }
}

public struct SafetyAssessment: Equatable, Sendable {
    public let tier: SafetySeverityTier
    public let matchedCategory: String?
    public let guidanceTitle: String?
    public let responseMessage: String?
    public let suggestEmergencyServices: Bool
    public let suggestTrustedContact: Bool
    public let suggestComfortMode: Bool
    public let suggestCrisisLifeline: Bool

    public static let safe = SafetyAssessment(
        tier: .none,
        matchedCategory: nil,
        guidanceTitle: nil,
        responseMessage: nil,
        suggestEmergencyServices: false,
        suggestTrustedContact: false,
        suggestComfortMode: false,
        suggestCrisisLifeline: false
    )
}

public struct TrustedContact: Codable, Equatable, Sendable {
    public var name: String
    public var phoneNumber: String
    public var relationship: String

    public init(name: String = "", phoneNumber: String = "", relationship: String = "Trusted Friend") {
        self.name = name
        self.phoneNumber = phoneNumber
        self.relationship = relationship
    }

    public var isConfigured: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !sanitizedPhoneDigits.isEmpty
    }

    public var sanitizedPhoneDigits: String {
        phoneNumber.filter { $0.isNumber || $0 == "+" }
    }

    public var telURL: URL? {
        guard !sanitizedPhoneDigits.isEmpty else { return nil }
        return URL(string: "tel://\(sanitizedPhoneDigits)")
    }

    public var smsURL: URL? {
        guard !sanitizedPhoneDigits.isEmpty else { return nil }
        return URL(string: "sms:\(sanitizedPhoneDigits)")
    }
}
