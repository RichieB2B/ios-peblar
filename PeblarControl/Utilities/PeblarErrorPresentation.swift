import Foundation
import PeblarCore
import SwiftUI

/// User-visible strings and debug logging for charger/API errors.
enum PeblarErrorPresentation {

    static func userFacingMessage(for error: Error) -> String {
        if let localized = error as? LocalizedError, let description = localized.errorDescription {
            return description
        }
        return error.localizedDescription
    }

    static func log(_ error: Error, context: String) {
        let line = "\(context): \(String(reflecting: error))"
        ApplicationLogStore.append(category: "ui", line)
        #if DEBUG
        print("[PeblarControl] \(line)")
        #endif
    }
}

/// Interval for dashboard and meter auto-refresh (`Timer.publish` on `RunLoop.Mode.common`).
enum PeblarPollingInterval {
    static let seconds: TimeInterval = 5
}

// MARK: - Retry UI

struct LoadErrorCallout: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                    .font(.caption)
                Button("Retry", action: retry)
            }
        }
    }
}
