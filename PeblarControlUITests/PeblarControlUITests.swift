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

    func testDashboardNetworkStatusOpensNetworkInformation() {
        let app = launchInDemoMode()
        let networkLink = app.buttons["dashboard.networkStatus"]
        if !networkLink.isHittable { app.swipeUp() }
        XCTAssertTrue(networkLink.waitForExistence(timeout: 5))
        networkLink.tap()
        XCTAssertTrue(app.navigationBars["Network"].waitForExistence(timeout: 5))
    }

    func testDashboardSmartChargingDismissesAfterSuccessfulModeSelection() {
        let app = launchInDemoMode()
        app.buttons["Charge"].tap()
        XCTAssertTrue(app.navigationBars["Smart Charging"].waitForExistence(timeout: 5))

        app.buttons["Fast Solar (grid + solar)"].tap()

        XCTAssertTrue(app.staticTexts["Smart charging mode updated to Fast Solar (grid + solar)."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["Dashboard"].waitForExistence(timeout: 3))
    }

    func testControlSmartChargingStaysOpenAfterSuccessfulModeSelection() {
        let app = launchInDemoMode()
        app.tabBars.buttons["Control"].tap()
        app.buttons["Smart Charging"].tap()
        XCTAssertTrue(app.navigationBars["Smart Charging"].waitForExistence(timeout: 5))

        app.buttons["Fast Solar (grid + solar)"].tap()

        XCTAssertTrue(app.staticTexts["Smart charging mode updated to Fast Solar (grid + solar)."].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertTrue(app.navigationBars["Smart Charging"].exists)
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
