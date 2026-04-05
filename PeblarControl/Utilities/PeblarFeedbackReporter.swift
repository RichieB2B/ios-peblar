import MetricKit
import OSLog

/// Logs decoding failures to a MetricKit diagnostic handle so they are automatically
/// included in the payload delivered to App Store Connect when a TestFlight user
/// submits feedback (Xcode Organizer → Feedback → Logs).
enum PeblarFeedbackReporter {

    private static let log = MXMetricManager.makeLogHandle(category: "decoding")

    /// Call this whenever a JSON decoding failure occurs.
    /// - Parameters:
    ///   - endpoint: The API path that produced the unreadable response (e.g. `"evinterface"`).
    ///   - rawData: The raw bytes returned by the charger.
    ///   - error: The `DecodingError` (or equivalent) that was thrown.
    static func reportDecodingFailure(endpoint: String, rawData: Data, error: Error) {
        let snippet = String(data: rawData, encoding: .utf8)
            .map { String($0.prefix(500)) }
            ?? "<non-UTF8 data, \(rawData.count) bytes>"
        os_log(
            .error,
            log: log,
            "Decoding failed at %{public}@: %{public}@\nRaw response: %{public}@",
            endpoint,
            error.localizedDescription,
            snippet
        )
    }
}
