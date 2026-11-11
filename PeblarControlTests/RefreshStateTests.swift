import XCTest
@testable import PeblarControl

@MainActor
final class RefreshStateTests: XCTestCase {
    func testConcurrentRefreshesShareResultAndWaitForCompletion() async {
        let state = RefreshState()
        let started = expectation(description: "Charger request started")
        let secondEntered = expectation(description: "Pull entered during request")
        var response: CheckedContinuation<Void, Never>?
        var requests = 0
        var displayedLimit = 16
        var pullFinished = false

        let timer = Task { @MainActor in
            await state.refresh {
                requests += 1
                await withCheckedContinuation { continuation in
                    response = continuation
                    started.fulfill()
                }
                displayedLimit = 32
            }
        }
        await fulfillment(of: [started], timeout: 2)
        let pull = Task { @MainActor in
            secondEntered.fulfill()
            await state.refresh { requests += 1 }
            pullFinished = true
        }
        await fulfillment(of: [secondEntered], timeout: 2)

        XCTAssertTrue(state.isRefreshing)
        XCTAssertFalse(pullFinished, "The pull must keep waiting while the timer request is pending")
        XCTAssertEqual(displayedLimit, 16)
        XCTAssertFalse(state.beginMutation(), "A save cannot start before the pending read finishes")
        response?.resume()
        await timer.value
        await pull.value

        XCTAssertEqual(requests, 1)
        XCTAssertEqual(displayedLimit, 32)
        XCTAssertTrue(pullFinished)
        XCTAssertFalse(state.isBusy)
    }

    func testRefreshDuringSaveDoesNotReadOrOverwriteSavedValue() async {
        let state = RefreshState()
        var displayedLimit = 32
        var requests = 0
        XCTAssertTrue(state.beginMutation())
        XCTAssertFalse(state.beginMutation(), "Concurrent writes must also be excluded")

        await state.refresh {
            requests += 1
            displayedLimit = 16
        }

        XCTAssertEqual(requests, 0)
        XCTAssertEqual(displayedLimit, 32)
        XCTAssertTrue(state.isMutating)
        state.endMutation()
        await state.refresh { requests += 1 }
        XCTAssertEqual(requests, 1)
        XCTAssertFalse(state.isBusy)
    }

    func testCompletedRefreshAllowsNextSaveAndRefresh() async {
        let state = RefreshState()
        var displayedLimit = 16
        await state.refresh { displayedLimit = 20 }
        XCTAssertTrue(state.beginMutation())
        displayedLimit = 32
        state.endMutation()

        await state.refresh { displayedLimit = 32 }

        XCTAssertEqual(displayedLimit, 32)
        XCTAssertFalse(state.isBusy)
    }

    func testFailedLoadCanBeRetriedAndClearItsError() async {
        enum LoadFailure: Error { case offline }
        let state = RefreshState()
        var error: Error?
        await state.refresh {
            do { throw LoadFailure.offline } catch let failure { error = failure }
        }
        XCTAssertNotNil(error)
        XCTAssertFalse(state.isBusy)

        await state.refresh { error = nil }

        XCTAssertNil(error)
        XCTAssertFalse(state.isBusy)
    }

    func testCancellingWaiterDoesNotReleaseGateOrDuplicateRequest() async {
        let state = RefreshState()
        let started = expectation(description: "Charger request started")
        var response: CheckedContinuation<Void, Never>?
        var requests = 0
        let first = Task { @MainActor in
            await state.refresh {
                requests += 1
                await withCheckedContinuation { continuation in
                    response = continuation
                    started.fulfill()
                }
            }
        }
        await fulfillment(of: [started], timeout: 2)
        first.cancel()
        XCTAssertTrue(state.isRefreshing)
        XCTAssertFalse(state.beginMutation())
        let nextEntered = expectation(description: "Next caller entered during request")
        let next = Task { @MainActor in
            nextEntered.fulfill()
            await state.refresh { requests += 1 }
        }
        await fulfillment(of: [nextEntered], timeout: 2)
        response?.resume()
        await next.value
        await first.value

        XCTAssertEqual(requests, 1)
        XCTAssertFalse(state.isBusy)
    }
}
