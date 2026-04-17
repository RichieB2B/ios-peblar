import XCTest

final class PeblarControlUITests: XCTestCase {

    func testLaunchShowsConnectChrome() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["Control my Peblar"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Connect to your Peblar EV charger"].exists)
    }
}
