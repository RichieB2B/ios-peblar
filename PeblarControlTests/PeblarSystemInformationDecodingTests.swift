import XCTest
@testable import PeblarControl

final class PeblarSystemInformationDecodingTests: XCTestCase {

    func testDecodesWhenHwFixedCableRatingOmitted() throws {
        let data = Data(minimalSystemInfoJSON(includingHwFixedCableRating: false).utf8)
        let info = try JSONDecoder().decode(PeblarSystemInformation.self, from: data)
        XCTAssertNil(info.hardwareFixedCableRating)
    }

    func testDecodesWhenHwFixedCableRatingPresent() throws {
        let data = Data(minimalSystemInfoJSON(includingHwFixedCableRating: true).utf8)
        let info = try JSONDecoder().decode(PeblarSystemInformation.self, from: data)
        XCTAssertEqual(info.hardwareFixedCableRating, 16)
    }

    func testDecodesCustomerUpdatePackagePubKeyWhenPresent() throws {
        let data = Data(minimalSystemInfoJSON(includingHwFixedCableRating: false, customerUpdatePackagePubKey: "ssh-ed25519 AAAAC3").utf8)
        let info = try JSONDecoder().decode(PeblarSystemInformation.self, from: data)
        XCTAssertEqual(info.customerUpdatePackagePubKey, "ssh-ed25519 AAAAC3")
    }

    /// Minimal `GET /api/v1/system/info` style payload (CodingKeys match `PeblarSystemInformation`).
    private func minimalSystemInfoJSON(includingHwFixedCableRating: Bool, customerUpdatePackagePubKey: String? = nil) -> String {
        let hwFixedLine = includingHwFixedCableRating ? "\"HwFixedCableRating\": 16,\n      " : ""
        let pubKeyLine: String
        if let key = customerUpdatePackagePubKey {
            pubKeyLine = "\"CustomerUpdatePackagePubKey\": \"\(key)\",\n      "
        } else {
            pubKeyLine = ""
        }
        return """
        {
          "CanChangeChargingPhases": false,
          "CanChargeSinglePhase": true,
          "CanChargeThreePhases": true,
          "CustomerId": "cid",
          \(pubKeyLine)"EthMacAddr": "00:11:22:33:44:55",
          "FwIdent": "1.0.0",
          "Hostname": "PBLR-TEST.local",
          \(hwFixedLine)"HwFwCompat": "compat",
          "HwHasBop": false,
          "HwHasBuzzer": false,
          "HwHasEichrechtLaserMarking": false,
          "HwHasEthernet": true,
          "HwHasLed": true,
          "HwHasLte": false,
          "HwHasMeter": true,
          "HwHasMeterDisplay": false,
          "HwHasPlc": false,
          "HwHasRfid": false,
          "HwHasRs485": false,
          "HwHasSocket": true,
          "HwHasTpm": false,
          "HwHasWlan": true,
          "HwMaxCurrent": 32,
          "HwOneOrThreePhase": 3,
          "MainboardPn": "MB-PN",
          "MainboardSn": "MB-SN",
          "MeterFwIdent": "mfw",
          "ProductModelName": "Model",
          "ProductPn": "PN",
          "ProductSn": "SN",
          "ProductVendorName": "Peblar",
          "WlanApMacAddr": "00:00:00:00:00:01",
          "WlanStaMacAddr": "00:00:00:00:00:02"
        }
        """
    }
}
