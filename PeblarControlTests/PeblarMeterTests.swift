import XCTest
@testable import PeblarControl

final class PeblarMeterTests: XCTestCase {

    func testTotalCurrentAmps() {
        let meter = PeblarMeter(
            currentPhase1: 1000,
            currentPhase2: 2000,
            currentPhase3: 500,
            energySession: 0,
            energyTotal: 0,
            powerPhase1: 0,
            powerPhase2: 0,
            powerPhase3: 0,
            powerTotal: 0,
            voltagePhase1: nil,
            voltagePhase2: nil,
            voltagePhase3: nil
        )
        XCTAssertEqual(meter.totalCurrentAmps, 3.5, accuracy: 0.0001)
    }

    func testEnergySessionKWh() {
        let meter = PeblarMeter(
            currentPhase1: 0,
            currentPhase2: 0,
            currentPhase3: 0,
            energySession: 18_400,
            energyTotal: 0,
            powerPhase1: 0,
            powerPhase2: 0,
            powerPhase3: 0,
            powerTotal: 0,
            voltagePhase1: nil,
            voltagePhase2: nil,
            voltagePhase3: nil
        )
        XCTAssertEqual(meter.energySessionKWh, 18.4, accuracy: 0.0001)
    }
}
