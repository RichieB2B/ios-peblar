import XCTest
@testable import PeblarControl

// MARK: - JSON decoding

final class FirmwareUpdateStatusEventDecodingTests: XCTestCase {

    func testDecodesEventFromExampleJSON() throws {
        let json = """
        {
          "data": {
            "status": "EFwUpdateErrNotIdle"
          },
          "topic": "/system/fwupdate/status",
          "type": "event"
        }
        """
        let event = try JSONDecoder().decode(FirmwareUpdateStatusEvent.self, from: Data(json.utf8))

        XCTAssertEqual(event.topic, "/system/fwupdate/status")
        XCTAssertEqual(event.type, "event")
        XCTAssertEqual(event.data.status, "EFwUpdateErrNotIdle")
    }

    func testDecodesSuccessStatus() throws {
        let json = """
        {"data":{"status":"EFwUpdateSuccess"},"topic":"/system/fwupdate/status","type":"event"}
        """
        let event = try JSONDecoder().decode(FirmwareUpdateStatusEvent.self, from: Data(json.utf8))
        XCTAssertEqual(event.data.status, "EFwUpdateSuccess")
    }
}

// MARK: - Status mapping

final class FirmwareUpdateStatusMappingTests: XCTestCase {

    func testSuccessIsTerminal() {
        XCTAssertTrue(FirmwareUpdateStatus(rawValue: "EFwUpdateSuccess").isTerminal)
    }

    func testDownloadFailedIsTerminal() {
        XCTAssertTrue(FirmwareUpdateStatus(rawValue: "EFwUpdateErrDownloadFailed").isTerminal)
    }

    func testNotIdleIsTerminal() {
        XCTAssertTrue(FirmwareUpdateStatus(rawValue: "EFwUpdateErrNotIdle").isTerminal)
    }

    func testSWUpdateIsTerminal() {
        XCTAssertTrue(FirmwareUpdateStatus(rawValue: "EFwUpdateErrSWUpdate").isTerminal)
    }

    func testUnknownStatusMapsToInternalError() {
        if case .internalError = FirmwareUpdateStatus(rawValue: "EFwUpdateErrSomethingNew") {
        } else {
            XCTFail("Unexpected status for unknown rawValue")
        }
    }

    func testInternalErrorIsTerminal() {
        XCTAssertTrue(FirmwareUpdateStatus(rawValue: "EFwUpdateErrInternal").isTerminal)
    }

    func testAllMapFileStatusesMapToCorrectCase() {
        // Mapping derived from Docs/ws/fwupdate-status-error.map
        let cases: [(String, FirmwareUpdateStatus)] = [
            ("EFwUpdateSuccess",            .success),
            ("EFwUpdateErrDownloadFailed",  .downloadFailed),
            ("EFwUpdateErrNotIdle",         .notIdle),
            ("EFwUpdateErrSWUpdate",        .swUpdate),
        ]
        for (raw, expected) in cases {
            let actual = FirmwareUpdateStatus(rawValue: raw)
            XCTAssertEqual(
                "\(actual)", "\(expected)",
                "Status '\(raw)' mapped to '\(actual)', expected '\(expected)'"
            )
        }
    }
}

// MARK: - Docs/ui bundle string regression

/// Reads Docs/ui/app.fef8777c.js (the charger's bundled web UI JavaScript) and verifies
/// that the `fw_upload_modal.error_messages` strings in Localizable.xcstrings still match
/// the bundled web UI source. If these assertions fail, review the new JS strings and
/// update Localizable.xcstrings accordingly.
final class FirmwareUpdateUIBundleRegressionTests: XCTestCase {

    private var jsContent: String = ""
    private var stringCatalog: LocalizableStringCatalog!

    /// Localization keys used by `UpdateView` for firmware update status messaging.
    private static let firmwareUpdateMessageKeys: [(label: String, key: String)] = [
        ("internal", "An internal error occurred during the firmware update."),
        ("download_failed", "Failed to download firmware update package. Please try again at a later time."),
        ("not_idle", "The system is not in the correct state to perform a firmware update. If the system is currently charging a vehicle, please stop charging before performing the firmware update."),
        ("swu_update", "The uploaded firmware was not accepted by the charger."),
        ("rebooting_in_progress_text", "The charger is rebooting, this can take several minutes. If connected with the Wi-Fi hotspot, you might need to manually connect to the charger on your device again."),
    ]

    /// Locales present in Docs/ui/app.fef8777c.js for fw_upload_modal.error_messages.
    private static let webUIBundleLocales = ["en", "de", "fr", "nl"]

    override func setUpWithError() throws {
        let projectRoot = URL(filePath: #file)
            .deletingLastPathComponent()
            .deletingLastPathComponent()

        let jsURL = projectRoot.appendingPathComponent("Docs/ui/app.fef8777c.js")
        jsContent = try String(contentsOf: jsURL, encoding: .utf8)
        XCTAssertFalse(jsContent.isEmpty, "Docs/ui/app.fef8777c.js is empty or missing")

        let catalogURL = projectRoot.appendingPathComponent("PeblarControl/Localizable.xcstrings")
        stringCatalog = try LocalizableStringCatalog(contentsOf: catalogURL)
    }

    func testFirmwareUpdateStringsFromCatalogMatchWebUIBundle() throws {
        for (label, key) in Self.firmwareUpdateMessageKeys {
            for locale in Self.webUIBundleLocales {
                let localized = try XCTUnwrap(
                    stringCatalog.localizedString(key: key, locale: locale),
                    "Missing \(locale) localization for '\(label)' in Localizable.xcstrings"
                )
                XCTAssertTrue(
                    jsContent.contains(localized),
                    "\(locale) '\(label)' from Localizable.xcstrings not found in Docs/ui/app.fef8777c.js"
                )
            }
        }
    }

    /// Spanish `fw_upload_modal.error_messages` strings are not present in this JS bundle.
    /// If this test starts failing, the bundle now contains Spanish and Localizable.xcstrings
    /// should be updated to use the official strings instead of the self-translated ones.
    func testSpanishFirmwareUpdateStringsAbsentFromWebUIBundle() throws {
        for (label, key) in Self.firmwareUpdateMessageKeys {
            let spanish = try XCTUnwrap(
                stringCatalog.localizedString(key: key, locale: "es"),
                "Missing es localization for '\(label)' in Localizable.xcstrings"
            )
            XCTAssertFalse(
                jsContent.contains(spanish),
                "Spanish '\(label)' from Localizable.xcstrings now appears in Docs/ui/app.fef8777c.js — update Localizable.xcstrings with the official translations."
            )
        }
    }
}

// MARK: - Localizable.xcstrings loader

private struct LocalizableStringCatalog {
    private let entries: [String: Entry]

    private struct Entry: Decodable {
        let localizations: [String: Localization]?
    }

    private struct Localization: Decodable {
        let stringUnit: StringUnit
    }

    private struct StringUnit: Decodable {
        let value: String
    }

    private struct Root: Decodable {
        let strings: [String: Entry]
    }

    init(contentsOf url: URL) throws {
        let data = try Data(contentsOf: url)
        entries = try JSONDecoder().decode(Root.self, from: data).strings
    }

    func localizedString(key: String, locale: String) -> String? {
        guard let entry = entries[key] else { return nil }
        if let localized = entry.localizations?[locale]?.stringUnit.value {
            return localized
        }
        if locale == "en" {
            return key
        }
        return nil
    }
}
