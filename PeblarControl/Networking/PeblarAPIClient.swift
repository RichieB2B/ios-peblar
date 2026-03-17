import Foundation

/// Token-based client for the Peblar local REST API at `/api/wlac/v1/`.
/// Mirrors the Python `PeblarApi` class.
final class PeblarAPIClient {

    private let host: String
    private let token: String
    private let session: URLSession
    private var baseURL: URL { URL(string: "http://\(host)/api/wlac/v1/")! }

    init(host: String, token: String) {
        self.host = host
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

    // MARK: - Request Primitives

    private func get<T: Decodable>(path: String) async throws -> T {
        let data = try await request(path: path, method: "GET", body: nil as Data?)
        return try decode(data)
    }

    @discardableResult
    private func patch<B: Encodable>(path: String, body: B) async throws -> Data {
        let data = try JSONEncoder().encode(body)
        return try await request(path: path, method: "PATCH", body: data)
    }

    @discardableResult
    private func request<B: DataProtocol>(path: String, method: String, body: B?) async throws -> Data {
        let url = baseURL.appendingPathComponent(path)
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(token, forHTTPHeaderField: "Authorization")
        if let body {
            req.httpBody = Data(body)
        }
        return try await execute(req)
    }

    private func execute(_ request: URLRequest) async throws -> Data {
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw PeblarError.invalidResponse }
            switch http.statusCode {
            case 200...299: return data
            case 401: throw PeblarError.authenticationFailed
            default: throw PeblarError.httpError(http.statusCode)
            }
        } catch let err as PeblarError {
            throw err
        } catch let err as URLError where err.code == .timedOut {
            throw PeblarError.timeout
        } catch {
            throw PeblarError.connectionFailed(error.localizedDescription)
        }
    }

    private func decode<T: Decodable>(_ data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw PeblarError.decodingFailed(error.localizedDescription)
        }
    }
}
