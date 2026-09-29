import Foundation
import PeblarCore
import PeblarModels

/// Decouples networking from keychain storage details.
/// Returns the charger password for a given host, or `nil` if unavailable.
typealias PeblarPasswordProvider = @Sendable (_ host: String) -> String?

/// Cookie-session client for the Peblar `/api/v1/` management API.
/// Mirrors the Python `Peblar` class.
@MainActor
final class PeblarSession {

    private let host: String
    private let passwordProvider: PeblarPasswordProvider
    private let session: URLSession
    private var rootURL: URL {
        guard let url = URL(string: "http://\(host)/") else {
            preconditionFailure("Invalid charger host: \(host)")
        }
        return url
    }
    private var baseURL: URL {
        guard let url = URL(string: "http://\(host)/api/v1/") else {
            preconditionFailure("Invalid charger host: \(host)")
        }
        return url
    }

    init(host: String, passwordProvider: @escaping PeblarPasswordProvider = { _ in nil }) {
        self.host = host
        self.passwordProvider = passwordProvider
        let config = URLSessionConfiguration.default
        config.httpCookieStorage = HTTPCookieStorage.shared
        config.httpCookieAcceptPolicy = .always
        config.timeoutIntervalForRequest = 10
        self.session = URLSession(configuration: config)
    }

    // MARK: - Auth

    func login(password: String) async throws {
        let body = ["Password": password, "PersistentSession": false] as [String: Any]
        try await post(path: "auth/login", body: body, allowRetry: false)
    }

    // MARK: - System

    func systemInformation() async throws -> PeblarSystemInformation {
        try await get(path: "system/info")
    }

    func identify() async throws {
        try await put(path: "system/identify")
    }

    func reboot() async throws {
        try await post(path: "system/reboot", body: ["RebootType": "HardReboot"])
    }

    func unlockSocket() async throws {
        let firmware = try await currentVersions().firmware
        try await postEmpty(path: Self.connectorPath(
            firmware: firmware,
            legacy: "system/socket-unlock",
            current: "connector/socket-unlock"
        ))
    }

    func connector() async throws -> PeblarConnector {
        let firmware = try await currentVersions().firmware
        return try await get(path: Self.connectorPath(
            firmware: firmware,
            legacy: "system/connector",
            current: "connector/plug-state"
        ))
    }

    // MARK: - Software Versions

    func currentVersions() async throws -> PeblarVersions {
        try await get(path: "system/software/automatic-update/current-versions")
    }

    func availableVersions() async throws -> PeblarVersions {
        try await get(path: "system/software/automatic-update/available-versions")
    }

    func update(packageType: String) async throws {
        try await post(path: "system/software/automatic-update/update", body: ["Package-Type": packageType])
    }

    static func connectorPath(firmware: String?, legacy: String, current: String) -> String {
        guard let firmware, !firmware.isEmpty else { return current }
        return firmware.compare("1.10", options: .numeric) == .orderedAscending ? legacy : current
    }

    // MARK: - User Configuration

    func userConfiguration() async throws -> PeblarUserConfiguration {
        try await get(path: "config/user")
    }

    func networkConfiguration() async throws -> PeblarNetworkConfiguration {
        try await get(path: "config/network")
    }

    func systemStatusWarningLabels() async throws -> PeblarSystemStatusWarningLabels {
        let html = try await getString(url: rootURL)
        let scriptURLs = PeblarSystemStatusWarningLabelParser.scriptURLs(in: html, baseURL: rootURL)
        var parsedLabels: [PeblarSystemStatusWarningLabels] = []
        var firstScriptError: Error?

        for scriptURL in scriptURLs {
            do {
                let javaScript = try await getString(url: scriptURL)
                if let labels = PeblarSystemStatusWarningLabelParser.warningLabels(in: javaScript) {
                    parsedLabels.append(labels)
                }
            } catch {
                if firstScriptError == nil {
                    firstScriptError = error
                }
            }
        }

        if let labels = parsedLabels.first {
            return labels
        }
        if let firstScriptError {
            throw firstScriptError
        }
        throw PeblarError.decodingFailed("No system_status warning labels found in charger web UI")
    }

    @discardableResult
    func patchUserConfiguration<T: Encodable>(_ body: T) async throws -> PeblarUserConfiguration {
        try await patch(path: "config/user", body: body)
    }

    func patchUserConfigurationVoid<T: Encodable>(_ body: T) async throws {
        _ = try await patchVoid(path: "config/user", body: body)
    }

    // MARK: - API Token

    func apiToken() async throws -> String {
        let tokenResponse: PeblarApiToken = try await get(path: "config/api-token")
        return tokenResponse.apiToken
    }

    func generateNewApiToken() async throws -> String {
        try await postEmpty(path: "config/api-token")
        let tokenResponse: PeblarApiToken = try await get(path: "config/api-token")
        return tokenResponse.apiToken
    }

    // MARK: - RFID Tags

    func rfidTokens() async throws -> [PeblarRfidToken] {
        let response: PeblarRfidTokenListResponse = try await get(path: "config/auth/standalonelist")
        return response.tokens
    }

    func addRfidToken(uid: String, description: String) async throws {
        let body = PeblarRfidToken(rfidTokenUid: uid, rfidTokenDescription: description)
        try await post(path: "config/auth/standalonelist", encodable: body)
    }

    func deleteRfidToken(uid: String) async throws {
        try await delete(path: "config/auth/standalonelist/\(uid)")
    }

    // MARK: - Meter History

    /// Returns charging sessions in a time range.
    /// - Parameters:
    ///   - start: Optional start timestamp (API format).
    ///   - stop: Optional stop timestamp (API format).
    func meterHistory(start: String? = nil, stop: String? = nil) async throws -> PeblarMeterHistory {
        var queryItems: [URLQueryItem] = []
        if let start, !start.isEmpty {
            queryItems.append(URLQueryItem(name: "StartTime", value: start))
        }
        if let stop, !stop.isEmpty {
            queryItems.append(URLQueryItem(name: "StopTime", value: stop))
        }
        let data = try await request(
            path: "statistics/meterhistory",
            method: "GET",
            body: nil as Data?,
            queryItems: queryItems
        )
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let noSessions = obj["NoSessions"] as? Bool,
           noSessions {
            return PeblarMeterHistory(sessions: [], corrupted: nil, corruptedSession: nil)
        }
        return try decode(data, path: "statistics/meterhistory")
    }

    // MARK: - Request Primitives

    private func get<T: Decodable>(path: String) async throws -> T {
        let data = try await request(path: path, method: "GET", body: nil as Data?)
        return try decode(data, path: path)
    }

    private func getString(url: URL) async throws -> String {
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        let data = try await execute(req)
        guard let string = String(data: data, encoding: .utf8) else {
            throw PeblarError.decodingFailed("Response from \(url.path) is not UTF-8 text")
        }
        return string
    }

    @discardableResult
    private func post(path: String, body: [String: Any], allowRetry: Bool = true) async throws -> Data {
        let data = try JSONSerialization.data(withJSONObject: body)
        return try await request(path: path, method: "POST", body: data, allowRetry: allowRetry)
    }

    @discardableResult
    private func post<T: Encodable>(path: String, encodable: T) async throws -> Data {
        let data = try JSONEncoder().encode(encodable)
        return try await request(path: path, method: "POST", body: data)
    }

    private func postEmpty(path: String) async throws {
        _ = try await request(path: path, method: "POST", body: nil as Data?)
    }

    @discardableResult
    private func put(path: String) async throws -> Data {
        try await request(path: path, method: "PUT", body: nil as Data?)
    }

    private func patch<T: Decodable, B: Encodable>(path: String, body: B) async throws -> T {
        let data = try JSONEncoder().encode(body)
        let responseData = try await request(path: path, method: "PATCH", body: data)
        return try decode(responseData, path: path)
    }

    @discardableResult
    private func patchVoid<B: Encodable>(path: String, body: B) async throws -> Data {
        let data = try JSONEncoder().encode(body)
        return try await request(path: path, method: "PATCH", body: data)
    }

    private func delete(path: String) async throws {
        _ = try await request(path: path, method: "DELETE", body: nil as Data?)
    }

    @discardableResult
    private func request<B: DataProtocol>(
        path: String,
        method: String,
        body: B?,
        allowRetry: Bool = true,
        queryItems: [URLQueryItem] = []
    ) async throws -> Data {
        var url = path.split(separator: "/", omittingEmptySubsequences: true)
            .map(String.init)
            .reduce(baseURL) { $0.appendingPathComponent($1) }
        if !queryItems.isEmpty, var components = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            components.queryItems = queryItems
            if let composed = components.url {
                url = composed
            }
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        if let body {
            req.httpBody = Data(body)
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        do {
            return try await execute(req)
        } catch PeblarError.authenticationFailed where allowRetry {
            try await refreshSessionFromProvider()
            return try await request(path: path, method: method, body: body, allowRetry: false, queryItems: queryItems)
        }
    }

    private func refreshSessionFromProvider() async throws {
        guard let password = passwordProvider(host) else {
            throw PeblarError.authenticationFailed
        }
        try await login(password: password)
    }

    private func execute(_ request: URLRequest) async throws -> Data {
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw PeblarError.invalidResponse }
            switch http.statusCode {
            case 200...299: return data
            case 401: throw PeblarError.authenticationFailed
            default:
                PeblarFeedbackReporter.reportHTTPError(
                    method: request.httpMethod ?? "?",
                    endpoint: request.url?.path ?? "?",
                    statusCode: http.statusCode,
                    requestBody: request.httpBody,
                    responseBody: data
                )
                throw PeblarError.httpError(http.statusCode)
            }
        } catch let err as PeblarError {
            throw err
        } catch let err as URLError where err.code == .timedOut {
            throw PeblarError.timeout
        } catch {
            throw PeblarError.connectionFailed(error.localizedDescription)
        }
    }

    private func decode<T: Decodable>(_ data: Data, path: String) throws -> T {
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            PeblarFeedbackReporter.reportDecodingFailure(endpoint: path, rawData: data, error: error)
            throw PeblarError.decodingFailed(error.localizedDescription)
        }
    }
}
