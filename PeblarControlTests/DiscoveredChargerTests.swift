import XCTest
@testable import PeblarControl

final class DiscoveredChargerTests: XCTestCase {

    func testPrimaryAddressUsesFirstAddress() {
        let c = DiscoveredCharger(
            hostname: "h.local",
            addresses: ["192.168.1.10", "h.local"],
            serialNumber: "1",
            softwareVersion: "1"
        )
        XCTAssertEqual(c.primaryAddress, "192.168.1.10")
    }

    func testPrimaryAddressFallsBackToHostname() {
        let c = DiscoveredCharger(
            hostname: "PBLR-1.local",
            addresses: [],
            serialNumber: "1",
            softwareVersion: "1"
        )
        XCTAssertEqual(c.primaryAddress, "PBLR-1.local")
    }

    func testIdentifiableIdMatchesHostname() {
        let c = DiscoveredCharger(
            hostname: "host",
            addresses: [],
            serialNumber: "1",
            softwareVersion: "1"
        )
        XCTAssertEqual(c.id, "host")
    }
}
