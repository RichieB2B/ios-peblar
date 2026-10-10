import XCTest

final class PeblarControlUITests: XCTestCase {

    func testLaunchShowsConnectChrome() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["EV Charge-R"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Connect to your Peblar EV charger"].exists)
    }

    func testSmartChargingDoesNotRequireApply() {
        let app = launchInDemoMode()
        app.tabBars.buttons["Control"].tap()
        app.buttons["Smart Charging"].tap()

        XCTAssertTrue(app.navigationBars["Smart Charging"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Apply"].exists)
    }

    func testEVInterfaceControlDoesNotRequireApply() {
        let app = launchInDemoMode()
        app.tabBars.buttons["Control"].tap()
        app.buttons["EV Interface Control"].tap()

        XCTAssertTrue(app.navigationBars["EV Interface Control"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Apply"].exists)
    }

    func testUserConfigurationDoesNotRequireSaveButtons() {
        let app = launchInDemoMode()
        app.tabBars.buttons["Settings"].tap()
        app.buttons["User Configuration"].tap()

        XCTAssertTrue(app.navigationBars["User Configuration"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Save Charge Limit"].exists)

        app.swipeUp()
        XCTAssertFalse(app.buttons["Save household limit"].exists)
    }

    func testDashboardChargeIconOpensSmartCharging() {
        let app = launchInDemoMode()
        let chargeLink = app.buttons["Charge"]

        XCTAssertTrue(chargeLink.waitForExistence(timeout: 5))
        chargeLink.tap()

        XCTAssertTrue(app.navigationBars["Smart Charging"].waitForExistence(timeout: 5))
    }

    private func launchInDemoMode() -> XCUIApplication {
        let app = XCUIApplication()
        app.launch()
        let demoButton = app.buttons["Try Demo Mode"]
        XCTAssertTrue(demoButton.waitForExistence(timeout: 5))
        demoButton.tap()
        XCTAssertTrue(app.tabBars.buttons["Dashboard"].waitForExistence(timeout: 5))
        return app
    }
}
