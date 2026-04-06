import Foundation

/// Aggregated charging energy and session counts grouped by authorisation token.
struct MeterHistoryAuthAggregate: Identifiable {
    let authToken: String?
    var id: String { authToken ?? "__none__" }
    let sessionCount: Int
    let totalEnergyMWh: Int
}

/// Pure helpers for meter history display and aggregation (mirrors python-peblar meterhistory).
enum MeterHistoryAnalytics {

    static func aggregatesByAuthToken(_ history: PeblarMeterHistory) -> [MeterHistoryAuthAggregate] {
        var counts: [String?: Int] = [:]
        var energies: [String?: Int] = [:]
        for s in history.sessions {
            let key: String? = {
                guard let t = s.authToken?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else {
                    return nil
                }
                return t
            }()
            counts[key, default: 0] += 1
            if let delta = sessionEnergyMWh(s) {
                energies[key, default: 0] += delta
            }
        }
        let keys = Set(counts.keys).union(energies.keys)
        let rows = keys.map { k in
            MeterHistoryAuthAggregate(authToken: k, sessionCount: counts[k, default: 0], totalEnergyMWh: energies[k, default: 0])
        }
        return rows.sorted { a, b in
            if a.totalEnergyMWh != b.totalEnergyMWh {
                return a.totalEnergyMWh > b.totalEnergyMWh
            }
            return (a.authToken ?? "") < (b.authToken ?? "")
        }
    }

    static func totalEnergyMWh(_ history: PeblarMeterHistory) -> Int {
        let sessions = history.sessions
        guard !sessions.isEmpty else { return 0 }
        let ends = sessions.compactMap(\.sessionEndEnergymWh)
        guard let maxEnd = ends.max() else { return 0 }
        let minStart = sessions.compactMap(\.sessionStartEnergymWh).min() ?? 0
        return max(0, maxEnd - minStart)
    }

    static func sessionEnergyMWh(_ s: PeblarMeterSession) -> Int? {
        guard let end = s.sessionEndEnergymWh, let start = s.sessionStartEnergymWh else { return nil }
        return end - start
    }

    static func formatKWh(fromMWh mWh: Int) -> String {
        PeblarModelsKWhFormat.kWhString3(Double(mWh) / 1_000_000.0)
    }

    static func authLabel(token: String?, descriptions: [String: String]) -> String {
        guard let token, !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "No authorisation token"
        }
        if let match = descriptions.first(where: { $0.key.caseInsensitiveCompare(token) == .orderedSame }),
           !match.value.isEmpty {
            return "\(match.value) (\(token))"
        }
        return token
    }

    static func isCorruptedSession(at index: Int, history: PeblarMeterHistory) -> Bool {
        guard let flags = history.corruptedSession, index < flags.count else { return false }
        return flags[index]
    }
}
