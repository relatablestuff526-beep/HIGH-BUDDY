import XCTest
@testable import HighBuddy

final class PersonalityTests: XCTestCase {
    func testAllSevenBuiltInPersonalitiesExist() {
        XCTAssertEqual(PersonalityCatalog.builtIn.count, 7)
        let ids = Set(PersonalityCatalog.builtIn.map(\.id))
        XCTAssertTrue(ids.contains(BuiltInPersonality.buddy.rawValue))
        XCTAssertTrue(ids.contains(BuiltInPersonality.comedian.rawValue))
        XCTAssertTrue(ids.contains(BuiltInPersonality.philosopher.rawValue))
        XCTAssertTrue(ids.contains(BuiltInPersonality.scienceNerd.rawValue))
        XCTAssertTrue(ids.contains(BuiltInPersonality.chillCompanion.rawValue))
        XCTAssertTrue(ids.contains(BuiltInPersonality.storyteller.rawValue))
        XCTAssertTrue(ids.contains(BuiltInPersonality.supportiveBuddy.rawValue))
    }

    func testPersonalityClampsTraitBounds() {
        let clamped = CompanionPersonality(
            id: "test",
            name: "Extreme",
            tagline: "Test",
            description: "Test",
            sfSymbol: "star",
            accentHex: "8B5CF6",
            humor: 5.0,
            energy: -2.0,
            formality: 1.5,
            curiosity: -0.1,
            speakingRate: 9.0
        )
        XCTAssertEqual(clamped.humor, 1.0)
        XCTAssertEqual(clamped.energy, 0.0)
        XCTAssertEqual(clamped.formality, 1.0)
        XCTAssertEqual(clamped.curiosity, 0.0)
        XCTAssertEqual(clamped.speakingRate, 0.65)
    }

    func testCustomPersonalityResolution() {
        let settings = AppSettings()
        let resolved = PersonalityCatalog.resolve(id: BuiltInPersonality.custom.rawValue, custom: settings.customPersonality)
        XCTAssertTrue(resolved.isCustom)
        XCTAssertEqual(resolved.name, settings.customPersonality.name)
    }
}
