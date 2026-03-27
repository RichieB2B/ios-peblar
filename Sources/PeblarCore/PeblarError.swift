import Foundation

public enum PeblarError: LocalizedError {
    case authenticationFailed
    case connectionFailed(String)
    case timeout
    case httpError(Int)
    case decodingFailed(String)
    case restApiNotEnabled
    case restApiNotAllowed
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .authenticationFailed:
            return "Authentication failed. Check the password and try again."
        case .connectionFailed(let detail):
            return "Could not connect to the charger: \(detail)"
        case .timeout:
            return "Connection timed out. Make sure you are on the same network as the charger."
        case .httpError(let code):
            return "The charger returned HTTP \(code)."
        case .decodingFailed(let detail):
            return "Failed to parse charger response: \(detail)"
        case .restApiNotEnabled:
            return "The local REST API is not enabled on this charger."
        case .restApiNotAllowed:
            return "The local REST API is not allowed on this charger."
        case .invalidResponse:
            return "Received an unexpected response from the charger."
        }
    }
}
