import Foundation

/// In-memory retention of diagnostic lines (also sent to `os_log` elsewhere) for user email export.
public enum ApplicationLogStore {

    private static let lock = NSLock()
    private static var lines: [String] = []
    private static let maxLines = 400

    public static func append(category: String, _ message: String) {
        let ts = timestamp()
        let entry = "[\(ts)] [\(category)] \(message)"
        lock.lock()
        defer { lock.unlock() }
        lines.append(entry)
        if lines.count > maxLines {
            lines.removeFirst(lines.count - maxLines)
        }
    }

    public static func recordSessionStart() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        append(category: "app", "Launched v\(version) (\(build))")
    }

    public static func exportText() -> String {
        lock.lock()
        defer { lock.unlock() }
        if lines.isEmpty {
            return NSLocalizedString(
                "No diagnostic entries have been recorded in this session yet.",
                bundle: .main,
                comment: "Placeholder when the in-app error log is empty"
            )
        }
        return lines.joined(separator: "\n")
    }

    private static let isoFormatter = ISO8601DateFormatter()

    private static func timestamp() -> String {
        isoFormatter.string(from: Date())
    }
}
