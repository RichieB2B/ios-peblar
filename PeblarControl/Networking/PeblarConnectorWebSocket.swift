import Foundation
import PeblarModels

/// Subscribes to `ws://host/api/v1/ws` with topic `/session/status/connector/1`
/// and yields decoded `event` messages until the stream is cancelled.
enum PeblarConnectorWebSocket {

    static let topic = "/session/status/connector/1"

    /// Yields decoded `ConnectorStatusEvent` messages until the stream is cancelled,
    /// then sends an unsubscribe message and closes the socket.
    static func events(host: String) -> AsyncStream<ConnectorStatusEvent> {
        AsyncStream { continuation in
            let trimmed = host.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let url = URL(string: "ws://\(trimmed)/api/v1/ws") else {
                continuation.finish()
                return
            }

            let task = URLSession.shared.webSocketTask(with: url)
            task.resume()

            let subscribe = #"{"action":"subscribe","topic":"/session/status/connector/1"}"#
            task.send(.string(subscribe)) { _ in }

            func receive() {
                task.receive { result in
                    switch result {
                    case .success(let message):
                        switch message {
                        case .string(let text):
                            if let data = text.data(using: .utf8),
                               let ev = try? JSONDecoder().decode(ConnectorStatusEvent.self, from: data) {
                                continuation.yield(ev)
                            }
                        case .data(let data):
                            if let ev = try? JSONDecoder().decode(ConnectorStatusEvent.self, from: data) {
                                continuation.yield(ev)
                            }
                        @unknown default:
                            break
                        }
                        receive()
                    case .failure:
                        continuation.finish()
                    }
                }
            }
            receive()

            continuation.onTermination = { _ in
                let unsub = #"{"action":"unsubscribe","topic":"/session/status/connector/1"}"#
                task.send(.string(unsub)) { _ in
                    task.cancel(with: .goingAway, reason: nil)
                }
            }
        }
    }
}
