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
/// that the `fw_upload_modal.error_messages` strings we depend on have not changed.
/// If these assertions fail, review the new strings and update Localizable.xcstrings accordingly.
final class FirmwareUpdateUIBundleRegressionTests: XCTestCase {

    private var jsContent: String = ""

    override func setUpWithError() throws {
        let testFileURL = URL(filePath: #file)
        let projectRoot = testFileURL
            .deletingLastPathComponent() // PeblarControlTests/
            .deletingLastPathComponent() // project root
        let jsURL = projectRoot.appendingPathComponent("Docs/ui/app.fef8777c.js")
        jsContent = try String(contentsOf: jsURL, encoding: .utf8)
        XCTAssertFalse(jsContent.isEmpty, "Docs/ui/app.fef8777c.js is empty or missing")
    }

    // MARK: English

    func testEnglishInternalError() {
        XCTAssertTrue(
            jsContent.contains("An internal error occurred during the firmware update."),
            "English 'internal' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    func testEnglishDownloadFailed() {
        XCTAssertTrue(
            jsContent.contains("Failed to download firmware update package. Please try again at a later time."),
            "English 'download_failed' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    func testEnglishNotIdle() {
        XCTAssertTrue(
            jsContent.contains("The system is not in the correct state to perform a firmware update. If the system is currently charging a vehicle, please stop charging before performing the firmware update."),
            "English 'not_idle' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    func testEnglishSWUpdate() {
        XCTAssertTrue(
            jsContent.contains("The uploaded firmware was not accepted by the charger."),
            "English 'swu_update' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    func testEnglishRebootingInProgress() {
        XCTAssertTrue(
            jsContent.contains("The charger is rebooting, this can take several minutes."),
            "English 'rebooting_in_progress_text' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    // MARK: German

    func testGermanInternalError() {
        XCTAssertTrue(
            jsContent.contains("Während der Aktualisierung der Firmware ist ein interner Fehler aufgetreten."),
            "German 'internal' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    func testGermanDownloadFailed() {
        XCTAssertTrue(
            jsContent.contains("Fehler beim Herunterladen des Firmware-Aktualisierungspakets."),
            "German 'download_failed' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    func testGermanNotIdle() {
        XCTAssertTrue(
            jsContent.contains("Das System befindet sich nicht im korrekten Zustand, um die Firmware zu aktualisieren."),
            "German 'not_idle' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    func testGermanSWUpdate() {
        XCTAssertTrue(
            jsContent.contains("Die hochgeladene Firmware wurde vom Ladegerät nicht akzeptiert."),
            "German 'swu_update' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    // MARK: French

    func testFrenchInternalError() {
        XCTAssertTrue(
            jsContent.contains("Une erreur interne s'est produite lors de la mise à jour du micrologiciel."),
            "French 'internal' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    func testFrenchDownloadFailed() {
        XCTAssertTrue(
            jsContent.contains("Échec du téléchargement du package de mise à jour du micrologiciel."),
            "French 'download_failed' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    func testFrenchNotIdle() {
        XCTAssertTrue(
            jsContent.contains("Le système n'est pas dans l'état correct pour effectuer une mise à jour du micrologiciel."),
            "French 'not_idle' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    func testFrenchSWUpdate() {
        XCTAssertTrue(
            jsContent.contains("Le micrologiciel téléchargé n'a pas été accepté par la borne."),
            "French 'swu_update' string changed or removed in Docs/ui/app.fef8777c.js"
        )
    }

    // MARK: Spanish (absent from source bundle)

    /// Spanish `fw_upload_modal.error_messages` strings are not present in this JS bundle.
    /// If this test starts failing, the bundle now contains Spanish and Localizable.xcstrings
    /// should be updated to use the official strings instead of the self-translated ones.
    func testSpanishFirmwareUpdateStringsAbsentFromBundle() {
        // Probe with a distinctive Spanish phrase that would appear if the locale were added.
        let spanishProbe = "actualización de firmware"
        XCTAssertFalse(
            jsContent.contains(spanishProbe),
            "Spanish fw_upload_modal strings now appear in Docs/ui/app.fef8777c.js — update Localizable.xcstrings with the official translations."
        )
    }
}
