import MetricKit
import OSLog
import PeblarCore

/// Logs API failures to MetricKit diagnostic handles so they are automatically
/// included in the payload delivered to App Store Connect when a TestFlight user
/// submits feedback (Xcode Organizer → Feedback → Logs).
enum PeblarFeedbackReporter {

    private static let decodingLog = MXMetricManager.makeLogHandle(category: "decoding")
    private static let httpLog = MXMetricManager.makeLogHandle(category: "http")

    /// Call this whenever a JSON decoding failure occurs.
    /// - Parameters:
    ///   - endpoint: The API path that produced the unreadable response (e.g. `"evinterface"`).
    ///   - rawData: The raw bytes returned by the charger.
    ///   - error: The `DecodingError` (or equivalent) that was thrown.
    static func reportDecodingFailure(endpoint: String, rawData: Data, error: Error) {
        let snippet = String(data: rawData, encoding: .utf8)
            .map { String($0.prefix(500)) }
            ?? "<non-UTF8 data, \(rawData.count) bytes>"
        let message =
            "Decoding failed at \(endpoint): \(error.localizedDescription)\nRaw response: \(snippet)"
        os_log(
            .error,
            log: decodingLog,
            "Decoding failed at %{public}@: %{public}@\nRaw response: %{public}@",
            endpoint,
            error.localizedDescription,
            snippet
        )
        ApplicationLogStore.append(category: "decoding", message)
    }

    /// Call this whenever the charger returns a non-2xx HTTP status (excluding 401, which is
    /// retried automatically and is not a meaningful error for diagnostics).
    /// - Parameters:
    ///   - method: The HTTP method (e.g. `"PATCH"`).
    ///   - endpoint: The URL path (e.g. `"/api/wlac/v1/evinterface"`).
    ///   - statusCode: The HTTP status code returned by the charger.
    ///   - requestBody: The JSON body sent to the charger, if any.
    ///   - responseBody: The raw response body returned by the charger.
    static func reportHTTPError(
        method: String,
        endpoint: String,
        statusCode: Int,
        requestBody: Data?,
        responseBody: Data
    ) {
        let reqSnippet = requestBody
            .flatMap { String(data: $0, encoding: .utf8) }
            .map { String($0.prefix(500)) }
            ?? "<none>"
        let resSnippet = String(data: responseBody, encoding: .utf8)
            .map { String($0.prefix(500)) }
            ?? "<non-UTF8, \(responseBody.count) bytes>"
        let message =
            "HTTP \(method) \(endpoint) → \(statusCode)\nRequest: \(reqSnippet)\nResponse: \(resSnippet)"
        os_log(
            .error,
            log: httpLog,
            "HTTP %{public}@ %{public}@ → %{public}d\nRequest: %{public}@\nResponse: %{public}@",
            method,
            endpoint,
            statusCode,
            reqSnippet,
            resSnippet
        )
        ApplicationLogStore.append(category: "http", message)
    }
}
