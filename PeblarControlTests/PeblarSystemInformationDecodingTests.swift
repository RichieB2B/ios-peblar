import XCTest
@testable import PeblarControl

final class NetworkConfigurationDecodingTests: XCTestCase {
    private let baseJSON = """
    {
      "NetMAlternativeDnsServerAddr": "", "NetMApEnable": false,
      "NetMDnsAuto": true, "NetMEthDhcpEnable": true, "NetMEthEnable": true,
      "NetMEthGatewayAddr": "", "NetMEthIpv4Addr": "", "NetMEthIpv4Netmask": "",
      "NetMLteApn": "example", "NetMLteApnAuth": "None", "NetMLteApnIp": "IPv4v6",
      "NetMLteApnPass": "", "NetMLteApnUser": "", "NetMLteEnable": false,
      "NetMLteNbIotEnable": false, "NetMLteSimPin": "", "NetMPreferredDnsServerAddr": "",
      "NetMSsid": "Example", "NetMWlanDhcpEnable": true, "NetMWlanEnable": true,
      "NetMWlanIpv4Addr": "", "NetMWlanIpv4Netmask": "",
      "NtpServer1": "pool.ntp.org", "NtpServer2": "time.example.org"
    }
    """

    func testDecodesNewResponseWithoutOcppPassword() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(baseJSON.utf8)) as? [String: Any])
        json["NetMIpv6Disable"] = false
        let config = try JSONDecoder().decode(PeblarNetworkConfiguration.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(config.ocppBasicAuthPassword)
        XCTAssertEqual(config.netMIpv6Disable, false)
        XCTAssertEqual(config.netMSsid, "Example")
        XCTAssertTrue(config.netMEthEnable)
    }

    func testDecodesLegacyResponseWithOcppPassword() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(baseJSON.utf8)) as? [String: Any])
        json["OcppBasicAuthPassword"] = "example-password"
        let config = try JSONDecoder().decode(PeblarNetworkConfiguration.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(config.ocppBasicAuthPassword, "example-password")
        XCTAssertNil(config.netMIpv6Disable)
    }

    func testDecodesDisabledIPv6() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(baseJSON.utf8)) as? [String: Any])
        json["NetMIpv6Disable"] = true
        let config = try JSONDecoder().decode(PeblarNetworkConfiguration.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(config.netMIpv6Disable, true)
    }
}

final class PublicKeyDetailsTests: XCTestCase {
    func testReadsECPublicKeyAttributesAndFingerprint() throws {
        let pem = """
        -----BEGIN PUBLIC KEY-----
        MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAErra4e3E1MFBVrGEDniaWXRIQEJmV
        l8vptjsHPVPhqsFFPTXyPeSSEVfPn1ff3tZSs0vgLf7q8jT2RIOtdJaWwQ==
        -----END PUBLIC KEY-----
        """
        let details = try XCTUnwrap(PublicKeyDetails(pem: pem))
        XCTAssertEqual(details.algorithm, "EC")
        XCTAssertEqual(details.keySize, 256)
        XCTAssertEqual(details.fingerprint, "47:98:47:5C:DA:E7:90:6E:46:A1:E0:85:1C:B5:15:C3:12:8B:62:BB:28:87:B6:36:59:90:83:E8:1D:AB:D0:2F")
    }

    func testRejectsMalformedPublicKey() {
        XCTAssertNil(PublicKeyDetails(pem: "-----BEGIN PUBLIC KEY-----\ninvalid\n-----END PUBLIC KEY-----"))
    }

    func testReadsRSAPublicKey() throws {
        let pem = """
        -----BEGIN PUBLIC KEY-----
        MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDPYYZE0FLRI+HzGNMKWIzOvLbW
        fCM86Vak5uXwUOH8N1dgabC+OEuL0kdmNjBTJWfaJngenoi9FZH7OCA4zVkO90xa
        YP2w0Tl8q4Na605qKPCk/fV3JwiCFThD7pjgdfyLCezUEjWYSnoJlwd9rXetPaJB
        OmX5Pl2m9WD5/Bmq5QIDAQAB
        -----END PUBLIC KEY-----
        """
        let details = try XCTUnwrap(PublicKeyDetails(pem: pem))
        XCTAssertEqual(details.algorithm, "RSA")
        XCTAssertEqual(details.keySize, 1024)
    }
}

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

final class PeblarSystemStatusWarningLabelParserTests: XCTestCase {

    func testExtractsScriptURLsFromIndexHTML() {
        let html = #"""
        <!doctype html>
        <script defer="defer" src="/js/chunk-vendors.f64d90a6.js"></script>
        <script defer="defer" src="/js/app.fef8777c.js"></script>
        <script src="relative.js"></script>
        """#
        let urls = PeblarSystemStatusWarningLabelParser.scriptURLs(
            in: html,
            baseURL: URL(string: "http://charger.local/")!
        )

        XCTAssertEqual(urls.map(\.absoluteString), [
            "http://charger.local/js/chunk-vendors.f64d90a6.js",
            "http://charger.local/js/app.fef8777c.js",
            "http://charger.local/relative.js",
        ])
    }

    func testExtractsEnglishSystemStatusWarningLabels() throws {
        let javaScript = #"""
        common:{system_status:e=>{const{normalize:t}=e;return t(["Status des Systems"])}},
        system_status:{1e4:e=>{const{normalize:t}=e;return t(["Zugangspunkt Kommunikation unterbrochen"])},10001:e=>{const{normalize:t}=e;return t(["Speicherplatz von offline OCPP Nachrichten ist voll"])}},
        common:{system_status:e=>{const{normalize:t}=e;return t(["System Status"])}},
        system_status:{1e4:e=>{const{normalize:t}=e;return t(["Backoffice communication lost"])},10001:e=>{const{normalize:t}=e;return t(["Offline OCPP message storage is full"])},10100:e=>{const{normalize:t}=e;return t(["Commissioning not completed"])}}
        """#

        let labels = try XCTUnwrap(PeblarSystemStatusWarningLabelParser.warningLabels(in: javaScript))

        XCTAssertEqual(labels.label(for: 10_000), "Backoffice communication lost")
        XCTAssertEqual(labels.label(for: 10_001), "Offline OCPP message storage is full")
        XCTAssertEqual(labels.label(for: 10_100), "Commissioning not completed")
    }
}

final class PeblarSystemDecodingTests: XCTestCase {

    func testDecodesNumericActiveErrorCodesAsInts() throws {
        let data = Data("""
        {
          "ActiveErrorCodes": [1006],
          "ActiveWarningCodes": [10000],
          "CellularSignalStrength": null,
          "FirmwareVersion": "1.0.0",
          "Force1PhaseAllowed": true,
          "PhaseCount": 3,
          "ProductPn": "PN",
          "ProductSn": "SN",
          "Uptime": 123,
          "WlanSignalStrength": -42
        }
        """.utf8)

        let system = try JSONDecoder().decode(PeblarSystem.self, from: data)

        XCTAssertEqual(system.activeErrorCodes, [1006])
        XCTAssertEqual(system.activeWarningCodes, [10000])
    }

    func testDecodesStringActiveErrorAndWarningCodesAsInts() throws {
        let data = Data("""
        {
          "ActiveErrorCodes": ["1006"],
          "ActiveWarningCodes": ["10000"],
          "CellularSignalStrength": null,
          "FirmwareVersion": "1.0.0",
          "Force1PhaseAllowed": true,
          "PhaseCount": 3,
          "ProductPn": "PN",
          "ProductSn": "SN",
          "Uptime": 123,
          "WlanSignalStrength": -42
        }
        """.utf8)

        let system = try JSONDecoder().decode(PeblarSystem.self, from: data)

        XCTAssertEqual(system.activeErrorCodes, [1006])
        XCTAssertEqual(system.activeWarningCodes, [10000])
    }

    func testDisplayedActiveErrorCodesUsesNumericCodes() throws {
        let system = PeblarSystem(
            activeErrorCodes: [1006],
            activeWarningCodes: [],
            cellularSignalStrength: nil,
            firmwareVersion: "1.0.0",
            forceSinglePhaseAllowed: true,
            phaseCount: 3,
            productPartNumber: "PN",
            productSerialNumber: "SN",
            uptime: 123,
            wlanSignalStrength: nil
        )

        XCTAssertEqual(system.displayedActiveErrorCodes, [1006])
    }
}

@MainActor
final class PeblarConnectorAPITests: XCTestCase {

    func testUsesLegacyPathsBeforeFirmware110() {
        XCTAssertEqual(
            PeblarSession.connectorPath(firmware: "1.9.0+1+WL-1", legacy: "legacy", current: "current"),
            "legacy"
        )
    }

    func testUsesCurrentPathsFromFirmware110() {
        XCTAssertEqual(
            PeblarSession.connectorPath(firmware: "1.10.0+1+WL-1", legacy: "legacy", current: "current"),
            "current"
        )
    }

    func testUsesCurrentPathsWhenFirmwareIsUnknown() {
        XCTAssertEqual(
            PeblarSession.connectorPath(firmware: nil, legacy: "legacy", current: "current"),
            "current"
        )
        XCTAssertEqual(
            PeblarSession.connectorPath(firmware: "", legacy: "legacy", current: "current"),
            "current"
        )
    }

    func testDecodesConnectorWithOptionalIdentifier() throws {
        let current = try JSONDecoder().decode(PeblarConnector.self, from: Data(#"{"ConnectorId":"1","PluggedInEV":false,"PluggedInEVSE":true}"#.utf8))
        let legacy = try JSONDecoder().decode(PeblarConnector.self, from: Data(#"{"PluggedInEV":false,"PluggedInEVSE":true}"#.utf8))

        XCTAssertEqual(current.connectorId, "1")
        XCTAssertNil(legacy.connectorId)
        XCTAssertFalse(current.pluggedInEV)
        XCTAssertTrue(current.pluggedInEVSE)
    }
}
