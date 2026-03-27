import XCTest
@testable import PeblarControl

final class PeblarMeterHistoryDecodingTests: XCTestCase {

    /// Sample payload aligned with `Docs/api/meterhistory.json` shape.
    private static let meterHistoryJSON = """
    {
      "Corrupted": false,
      "CorruptedSession": [false, false],
      "Session": [
        {
          "AuthToken": "TAG_A",
          "Checksum": 0,
          "SessionEndEnergymWh": 2000000000,
          "SessionEndTime": 1700000100,
          "SessionNumber": 1,
          "SessionStartEnergymWh": 1990000000,
          "SessionStartTime": 1700000000
        },
        {
          "AuthToken": "TAG_A",
          "Checksum": 0,
          "SessionEndEnergymWh": 2010000000,
          "SessionEndTime": 1700000300,
          "SessionNumber": 2,
          "SessionStartEnergymWh": 2000000000,
          "SessionStartTime": 1700000200
        }
      ]
    }
    """

    func testDecodeMeterHistoryFixture() throws {
        let data = Data(Self.meterHistoryJSON.utf8)
        let history = try JSONDecoder().decode(PeblarMeterHistory.self, from: data)
        XCTAssertEqual(history.sessions.count, 2)
        XCTAssertEqual(history.corrupted, Optional(false))
        XCTAssertEqual(history.corruptedSession?.count, 2)
        XCTAssertEqual(history.sessions[0].authToken, "TAG_A")
        XCTAssertEqual(history.sessions[1].authToken, "TAG_A")
    }

}
