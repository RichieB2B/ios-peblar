import XCTest
@testable import PeblarControl

final class SmartChargingModeTests: XCTestCase {

    func testCustomSolarMapsToAndFromAPIValue() throws {
        XCTAssertEqual(SolarChargingMode(rawValue: "CustomSolar"), .customSolar)

        let request = PeblarSmartChargingRequest(mode: .customSolar)
        let data = try JSONEncoder().encode(request)
        let payload = try JSONSerialization.jsonObject(with: data) as? [String: Any]

        XCTAssertEqual(payload?["SolarChargingEnable"] as? Bool, true)
        XCTAssertEqual(payload?["SolarChargingMode"] as? String, "CustomSolar")
        XCTAssertEqual(payload?["ScheduledChargingEnable"] as? Bool, false)
    }
}
