import XCTest
import PeblarCore
@testable import PeblarControl

final class PeblarErrorTests: XCTestCase {

    func testErrorDescriptionsAreNonEmpty() {
        let cases: [PeblarError] = [
            .authenticationFailed,
            .connectionFailed("detail"),
            .timeout,
            .httpError(500),
            .decodingFailed("bad json"),
            .restApiNotEnabled,
            .restApiNotAllowed,
            .invalidResponse,
        ]
        for err in cases {
            XCTAssertNotNil(err.errorDescription)
            XCTAssertFalse(err.errorDescription!.isEmpty, "\(err)")
        }
    }

    func testConnectionFailedIncludesDetail() {
        let err = PeblarError.connectionFailed("offline")
        XCTAssertTrue(err.errorDescription?.contains("offline") ?? false)
    }
}
