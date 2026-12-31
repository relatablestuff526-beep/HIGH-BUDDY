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

        XCTAssertTrue(app.staticTexts["Welcome to HIGH BUDDY"].waitForExistence(timeout: 12))
        let primaryButton = app.buttons["onboardingPrimaryButton"]
        XCTAssertTrue(primaryButton.waitForExistence(timeout: 5))
        primaryButton.tap()
        primaryButton.tap()
        primaryButton.tap()

        XCTAssertTrue(app.staticTexts["HIGH BUDDY"].waitForExistence(timeout: 12))
    }

    func testNavigateModelLibraryAndMemoryCenter() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITesting", "-SkipOnboarding"]
        app.launch()

        // Navigate to Settings tab and open Model Library
        XCTAssertTrue(app.tabBars.buttons["Settings"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Settings"].tap()
        let modelLibraryButton = app.buttons["settings-model-library-button"]
        XCTAssertTrue(modelLibraryButton.waitForExistence(timeout: 10))
        modelLibraryButton.tap()
        XCTAssertTrue(app.navigationBars["Model Library"].waitForExistence(timeout: 10))
        let doneButton = app.navigationBars["Model Library"].buttons["Done"]
        XCTAssertTrue(doneButton.waitForExistence(timeout: 5))
        doneButton.tap()

        // Open Memory Center
        let memoryButton = app.buttons["settings-memory-center-button"]
        XCTAssertTrue(memoryButton.waitForExistence(timeout: 10))
        memoryButton.tap()
        XCTAssertTrue(app.navigationBars["Memory Center"].waitForExistence(timeout: 10))
    }
}
