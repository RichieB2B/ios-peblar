import Foundation
import PeblarModels

/// Subscribes to `GET ws://host/api/v1/ws` with topic `/network/status` (see `ws-network-status-subscribe.json`).
enum PeblarNetworkStatusWebSocket {

    /// Yields decoded `event` messages until the stream is cancelled (then sends unsubscribe).
    static func events(host: String) -> AsyncStream<NetworkStatusEvent> {
        AsyncStream { continuation in
            let trimmed = host.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let url = URL(string: "ws://\(trimmed)/api/v1/ws") else {
                continuation.finish()
                return
            }

            let task = URLSession.shared.webSocketTask(with: url)
            task.resume()

            let subscribe = #"{"action":"subscribe","topic":"/network/status"}"#
            task.send(.string(subscribe)) { _ in }

            func receive() {
                task.receive { result in
                    switch result {
                    case .success(let message):
                        switch message {
                        case .string(let text):
                            if let data = text.data(using: .utf8),
                               let ev = try? JSONDecoder().decode(NetworkStatusEvent.self, from: data) {
                                continuation.yield(ev)
                            }
                        case .data(let data):
                            if let ev = try? JSONDecoder().decode(NetworkStatusEvent.self, from: data) {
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
                let unsub = #"{"action":"unsubscribe","topic":"/network/status"}"#
                task.send(.string(unsub)) { _ in
                    task.cancel(with: .goingAway, reason: nil)
                }
            }
        }
    }
}
