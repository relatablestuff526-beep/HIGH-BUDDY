import XCTest

final class HighBuddyUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testLaunchAndNavigateCoreTabs() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITesting", "-SkipOnboarding"]
        app.launch()

        // Verify Home dashboard loads
        XCTAssertTrue(app.staticTexts["HIGH BUDDY"].waitForExistence(timeout: 8))

        // Navigate to Chat tab
        app.tabBars.buttons["Chat"].tap()
        let composer = app.textFields.firstMatch
        XCTAssertTrue(composer.waitForExistence(timeout: 5))

        // Navigate to Fun (Entertainment) tab
        app.tabBars.buttons["Fun"].tap()
        XCTAssertTrue(app.navigationBars["Entertainment"].waitForExistence(timeout: 5))

        // Navigate to Comfort tab
        app.tabBars.buttons["Comfort"].tap()
        XCTAssertTrue(app.staticTexts["Comfort Mode"].waitForExistence(timeout: 5))

        // Navigate to Settings tab
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
    }

    func testOnboardingFlowCompletesToHome() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITesting"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Welcome to HIGH BUDDY"].waitForExistence(timeout: 8))
        app.buttons["Continue"].tap()
        app.buttons["Continue"].tap()
        let meetButton = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Meet'")).firstMatch
        XCTAssertTrue(meetButton.waitForExistence(timeout: 5))
        meetButton.tap()

        XCTAssertTrue(app.staticTexts["HIGH BUDDY"].waitForExistence(timeout: 8))
    }
}
