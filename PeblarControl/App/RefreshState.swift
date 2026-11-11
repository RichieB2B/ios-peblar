import Observation

/// Coalesces refresh requests and keeps reads from overlapping edits on a screen.
@MainActor
@Observable
final class RefreshState {
    private(set) var isRefreshing = false
    private(set) var isMutating = false
    @ObservationIgnored private var refreshTask: Task<Void, Never>?

    var isBusy: Bool { isRefreshing || isMutating }

    /// Every caller waits for the same operation, including a pull during a timer refresh.
    /// Cancelling a waiter does not release the gate while the operation is still running.
    func refresh(_ operation: @escaping @MainActor () async -> Void) async {
        guard !isMutating else { return }
        if let refreshTask {
            await refreshTask.value
            return
        }

        isRefreshing = true
        let task = Task { await operation() }
        refreshTask = task
        await task.value
        refreshTask = nil
        isRefreshing = false
    }

    func beginMutation() -> Bool {
        guard !isBusy else { return false }
        isMutating = true
        return true
    }

    func endMutation() {
        isMutating = false
    }
}
