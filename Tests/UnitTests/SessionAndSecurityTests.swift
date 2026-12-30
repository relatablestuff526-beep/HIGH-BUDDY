import XCTest
@testable import HighBuddy

final class SessionAndSecurityTests: XCTestCase {
    func testTrustedContactSanitizationAndURLs() {
        let contact = TrustedContact(name: "Alex", phoneNumber: "(555) 123-4567", relationship: "Best Friend")
        XCTAssertTrue(contact.isConfigured)
        XCTAssertEqual(contact.sanitizedPhoneDigits, "5551234567")
        XCTAssertEqual(contact.telURL?.absoluteString, "tel://5551234567")
        XCTAssertEqual(contact.smsURL?.absoluteString, "sms:5551234567")

        let empty = TrustedContact()
        XCTAssertFalse(empty.isConfigured)
        XCTAssertNil(empty.telURL)
    }

    func testSessionDurationFormatting() {
        let start = Date().addingTimeInterval(-3725) // 1h 2m 5s
        let session = CompanionSession(startedAt: start, endedAt: Date(), moodCheckIn: .calm)
        XCTAssertFalse(session.isActive)
        XCTAssertEqual(DateFormatting.durationString(session.durationSeconds), "1h 02m")
    }

    func testPrivacyAuditGuaranteesPresent() {
        XCTAssertGreaterThanOrEqual(PrivacyAuditInfo.guarantees.count, 5)
        XCTAssertTrue(PrivacyAuditInfo.guarantees.contains { $0.title.contains("Local-First") })
        XCTAssertTrue(PrivacyAuditInfo.guarantees.contains { $0.title.contains("No Background Audio") })
    }
}
