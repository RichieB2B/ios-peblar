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

    // MARK: - Pull to refresh (demo mode)

    func testDashboardPullToRefreshKeepsDashboard() {
        let app = launchInDemoMode()
        XCTAssertTrue(app.staticTexts["EV Status"].waitForExistence(timeout: 5))

        app.swipeDown()

        XCTAssertTrue(app.navigationBars["Dashboard"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["EV Status"].exists)
    }

    func testUserConfigurationPullToRefreshResynchronizesChargeLimit() {
        let app = launchInDemoMode()
        app.tabBars.buttons["Settings"].tap()
        app.buttons["User Configuration"].tap()
        XCTAssertTrue(app.navigationBars["User Configuration"].waitForExistence(timeout: 5))

        let limit = app.sliders["userConfig.chargeLimit"]
        let value = app.staticTexts["userConfig.chargeLimitValue"]
        XCTAssertTrue(limit.waitForExistence(timeout: 5))
        let ready = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "enabled == true"), object: limit
        )
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 5), .completed)
        XCTAssertEqual(value.label, "16 A")

        // Demo mode has no write session, so editing changes only the local slider.
        // A real refresh must restore the 16 A value held in the demo configuration.
        limit.adjust(toNormalizedSliderPosition: 1)
        XCTAssertEqual(value.label, "32 A")

        // The default app swipe moves only 200 points on this simulator. A large
        // navigation title can absorb that pull before the refresh threshold is crossed.
        // Start on text rather than a slider, then pull through half the screen height.
        let pullStart = value.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let pullEnd = pullStart.withOffset(CGVector(dx: 0, dy: app.frame.height * 0.5))
        pullStart.press(forDuration: 0.1, thenDragTo: pullEnd)

        let restored = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == %@", "16 A"), object: value
        )
        XCTAssertEqual(XCTWaiter.wait(for: [restored], timeout: 5), .completed)
    }

    func testEVInterfaceControlPullToRefreshKeepsScreen() {
        let app = launchInDemoMode()
        app.tabBars.buttons["Control"].tap()
        app.buttons["EV Interface Control"].tap()
        XCTAssertTrue(app.navigationBars["EV Interface Control"].waitForExistence(timeout: 5))

        app.swipeDown()

        XCTAssertTrue(app.navigationBars["EV Interface Control"].exists)
        XCTAssertTrue(app.staticTexts["Current EV Status"].exists)
    }

    func testVersionsPullToRefreshKeepsVersions() {
        let app = launchInDemoMode()
        app.tabBars.buttons["Settings"].tap()
        let versionsButton = app.buttons["Versions & Updates"]
        if !versionsButton.isHittable { app.swipeUp() }
        versionsButton.tap()
        XCTAssertTrue(app.navigationBars["Versions & Updates"].waitForExistence(timeout: 5))

        // Demo mode has no charger session: VersionsView.load() returns at its guard, so the pull
        // exercises the early-return refresh path. Content stays empty; the screen must survive.
        app.swipeDown()

        XCTAssertTrue(app.navigationBars["Versions & Updates"].exists)
        XCTAssertTrue(app.staticTexts["Versions & Updates"].exists)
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
