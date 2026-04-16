import Foundation
import PeblarCore
import PeblarModels

/// Token-based client for the Peblar local REST API at `/api/wlac/v1/`.
/// Mirrors the Python `PeblarApi` class.
@MainActor
final class PeblarAPIClient {

    private let host: String
    private let passwordProvider: PeblarPasswordProvider
    private var token: String
    private let session: URLSession
    private var baseURL: URL {
        guard let url = URL(string: "http://\(host)/api/wlac/v1/") else {
            preconditionFailure("Invalid charger host: \(host)")
        }
        return url
    }

    init(host: String, token: String, passwordProvider: @escaping PeblarPasswordProvider = { _ in nil }) {
        self.host = host
        self.passwordProvider = passwordProvider
        self.token = token
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        self.session = URLSession(configuration: config)
    }

    // MARK: - EV Interface

    func evInterface() async throws -> PeblarEVInterface {
        try await get(path: "evinterface")
    }

    func setEvInterface(chargeCurrentLimitAmps: Int? = nil, forceSinglePhase: Bool? = nil) async throws -> PeblarEVInterface {
        let change = PeblarEVInterfaceChange(
            chargeCurrentLimit: chargeCurrentLimitAmps.map { $0 * 1000 },
            forceSinglePhase: forceSinglePhase
        )
        try await patch(path: "evinterface", body: change)
        return try await evInterface()
    }

    // MARK: - Health

    func health() async throws -> PeblarHealth {
        try await get(path: "health")
    }

    // MARK: - Meter

    func meter() async throws -> PeblarMeter {
        try await get(path: "meter")
    }

    // MARK: - System

    func system() async throws -> PeblarSystem {
        try await get(path: "system")
    }

    /// POST `system/socket-unlock` — releases the charge port / cable lock when the hardware supports it.
    func unlockSocket() async throws {
        try await post(path: "system/socket-unlock", body: nil)
    }

    // MARK: - Request Primitives

    private func get<T: Decodable>(path: String) async throws -> T {
        let data = try await request(path: path, method: "GET", body: nil as Data?)
        return try decode(data, path: path)
    }

    @discardableResult
    private func patch<B: Encodable>(path: String, body: B) async throws -> Data {
        let data = try JSONEncoder().encode(body)
        return try await request(path: path, method: "PATCH", body: data)
    }

    @discardableResult
    private func post(path: String, body: Data?) async throws -> Data {
        if let body {
            return try await request(path: path, method: "POST", body: body)
        }
        return try await request(path: path, method: "POST", body: nil as Data?)
    }

    private func url(for path: String) -> URL {
        path.split(separator: "/", omittingEmptySubsequences: true)
            .map(String.init)
            .reduce(baseURL) { $0.appendingPathComponent($1) }
    }

    @discardableResult
    private func request<B: DataProtocol>(path: String, method: String, body: B?, allowRetry: Bool = true) async throws -> Data {
        let url = url(for: path)
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue(token, forHTTPHeaderField: "Authorization")
        if let body {
            req.httpBody = Data(body)
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        do {
            return try await execute(req)
        } catch PeblarError.authenticationFailed where allowRetry {
            try await refreshTokenFromProvider()
            return try await request(path: path, method: method, body: body, allowRetry: false)
        }
    }

    private func refreshTokenFromProvider() async throws {
        guard let password = passwordProvider(host) else {
            throw PeblarError.authenticationFailed
        }
        let session = PeblarSession(host: host, passwordProvider: passwordProvider)
        try await session.login(password: password)
        token = try await session.apiToken()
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
