import XCTest
@testable import PeblarControl

final class MeterHistoryAnalyticsTests: XCTestCase {

    func testSessionEnergyMWh() {
        let s = PeblarMeterSession(
            sessionStartTime: 1,
            sessionEndTime: 2,
            authToken: "x",
            checksum: nil,
            sessionNumber: 1,
            sessionStartEnergymWh: 100,
            sessionEndEnergymWh: 250
        )
        XCTAssertEqual(MeterHistoryAnalytics.sessionEnergyMWh(s), 150)
    }

    func testSessionEnergyMWhNilWhenIncomplete() {
        let s = PeblarMeterSession(
            sessionStartTime: 1,
            sessionEndTime: nil,
            authToken: nil,
            checksum: nil,
            sessionNumber: 1,
            sessionStartEnergymWh: 100,
            sessionEndEnergymWh: nil
        )
        XCTAssertNil(MeterHistoryAnalytics.sessionEnergyMWh(s))
    }

    func testTotalEnergyMWh() {
        let history = PeblarMeterHistory(
            sessions: [
                makeSession(startWh: 100, endWh: 200),
                makeSession(startWh: 200, endWh: 350),
            ],
            corrupted: nil,
            corruptedSession: nil
        )
        XCTAssertEqual(MeterHistoryAnalytics.totalEnergyMWh(history), 250)
    }

    func testAggregatesByAuthToken() {
        let history = PeblarMeterHistory(
            sessions: [
                makeSession(token: "A", startWh: 0, endWh: 1000),
                makeSession(token: "A", startWh: 1000, endWh: 3000),
                makeSession(token: nil, startWh: 10, endWh: 20),
            ],
            corrupted: nil,
            corruptedSession: nil
        )
        let rows = MeterHistoryAnalytics.aggregatesByAuthToken(history)
        XCTAssertEqual(rows.count, 2)
        let rowA = rows.first { $0.authToken == "A" }
        XCTAssertEqual(rowA?.sessionCount, 2)
        XCTAssertEqual(rowA?.totalEnergyMWh, 3000)
        let rowNone = rows.first { $0.authToken == nil }
        XCTAssertEqual(rowNone?.sessionCount, 1)
        XCTAssertEqual(rowNone?.totalEnergyMWh, 10)
    }

    func testAuthLabel() {
        XCTAssertEqual(
            MeterHistoryAnalytics.authLabel(token: nil, descriptions: [:]),
            "No authorization token"
        )
        XCTAssertEqual(
            MeterHistoryAnalytics.authLabel(token: "  ", descriptions: [:]),
            "No authorization token"
        )
        XCTAssertEqual(
            MeterHistoryAnalytics.authLabel(token: "abc", descriptions: ["ABC": "Home"]),
            "Home (abc)"
        )
        XCTAssertEqual(
            MeterHistoryAnalytics.authLabel(token: "solo", descriptions: [:]),
            "solo"
        )
    }

    func testFormatKWh() {
        XCTAssertEqual(
            MeterHistoryAnalytics.formatKWh(fromMWh: 1_000_000),
            PeblarModelsKWhFormat.kWhString3(1.0)
        )
        XCTAssertEqual(
            MeterHistoryAnalytics.formatKWh(fromMWh: 500_000),
            PeblarModelsKWhFormat.kWhString3(0.5)
        )
    }

    func testIsCorruptedSession() {
        let history = PeblarMeterHistory(
            sessions: [makeSession(token: "a", startWh: 0, endWh: 1)],
            corrupted: nil,
            corruptedSession: [true]
        )
        XCTAssertTrue(MeterHistoryAnalytics.isCorruptedSession(at: 0, history: history))
        XCTAssertFalse(MeterHistoryAnalytics.isCorruptedSession(at: 1, history: history))
    }

    private func makeSession(
        token: String? = "T",
        startWh: Int,
        endWh: Int
    ) -> PeblarMeterSession {
        PeblarMeterSession(
            sessionStartTime: 0,
            sessionEndTime: 1,
            authToken: token,
            checksum: nil,
            sessionNumber: nil,
            sessionStartEnergymWh: startWh,
            sessionEndEnergymWh: endWh
        )
    }
}
