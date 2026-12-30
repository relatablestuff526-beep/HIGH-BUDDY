import Foundation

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
