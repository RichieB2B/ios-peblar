import SwiftUI

private enum SessionHistoryDisplayMode: String, CaseIterable {
    case sessions = "Sessions"
    case byToken = "By token"
}

struct SessionHistoryView: View {

    @Environment(AppEnvironment.self) private var appEnv

    @State private var startDate = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    @State private var endDate = Date()
    @State private var displayMode: SessionHistoryDisplayMode = .sessions

    @State private var history: PeblarMeterHistory?
    @State private var tokenDescriptions: [String: String] = [:]
    @State private var isLoading = false
    @State private var errorMessage: String?

    private static let apiFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private var aggregates: [AuthTokenAggregateRow] {
        guard let history else { return [] }
        return Self.aggregatesByAuthToken(history)
    }

    private var dateRangeInvalid: Bool {
        Calendar.current.startOfDay(for: startDate) > Calendar.current.startOfDay(for: endDate)
    }

    var body: some View {
        Form {
            Section {
                DatePicker("Start", selection: $startDate, displayedComponents: [.date])
                DatePicker("End", selection: $endDate, displayedComponents: [.date])
            } header: {
                Text("Time range")
            }

            Section {
                Picker("View", selection: $displayMode) {
                    ForEach(SessionHistoryDisplayMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section {
                Button {
                    Task { await loadHistory() }
                } label: {
                    HStack {
                        Spacer()
                        if isLoading { ProgressView().padding(.trailing, 6) }
                        Text(isLoading ? "Loading…" : "Load history")
                        Spacer()
                    }
                }
                .disabled(isLoading || dateRangeInvalid)
            }

            if dateRangeInvalid {
                Section {
                    Text("Start date must be on or before end date.")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            if let history, !history.sessions.isEmpty {
                Section {
                    let total = Self.totalEnergyMWh(history)
                    LabeledContent("Total energy (span)") {
                        Text("\(Self.formatKWh(fromMWh: total)) kWh")
                            .monospacedDigit()
                    }
                    LabeledContent("Sessions") {
                        Text("\(history.sessions.count)")
                            .monospacedDigit()
                    }
                } header: {
                    Text("Summary")
                }

                if displayMode == .sessions {
                    Section {
                        ForEach(Array(history.sessions.enumerated()), id: \.element.id) { index, session in
                            sessionRow(session: session, index: index, history: history)
                        }
                    } header: {
                        Text("Charging sessions")
                    }
                } else {
                    Section {
                        ForEach(aggregates) { row in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(Self.authLabel(token: row.authToken, descriptions: tokenDescriptions))
                                    .font(.subheadline.weight(.medium))
                                HStack {
                                    Text("\(row.sessionCount) session\(row.sessionCount == 1 ? "" : "s")")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text("\(Self.formatKWh(fromMWh: row.totalEnergyMWh)) kWh")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    } header: {
                        Text("Energy by authorisation token")
                    }
                }
            } else if let history, history.sessions.isEmpty, errorMessage == nil, !isLoading {
                Section {
                    ContentUnavailableView(
                        "No sessions",
                        systemImage: "chart.bar.doc.horizontal",
                        description: Text("No charging sessions in this range.")
                    )
                    .listRowBackground(Color.clear)
                }
            }
        }
        .navigationTitle("Session history")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadHistory()
        }
    }

    @ViewBuilder
    private func sessionRow(session: PeblarMeterSession, index: Int, history: PeblarMeterHistory) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(timeRangeLabel(session: session))
                    .font(.subheadline.weight(.medium))
                Spacer()
                if let mWh = Self.sessionEnergyMWh(session) {
                    Text("\(Self.formatKWh(fromMWh: mWh)) kWh")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                } else {
                    Text("—")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            Text(Self.authLabel(token: session.authToken, descriptions: tokenDescriptions))
                .font(.caption)
                .foregroundStyle(.secondary)
            if Self.isCorruptedSession(at: index, history: history) {
                Label("Session validation failed", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 4)
    }

    private func timeRangeLabel(session: PeblarMeterSession) -> String {
        let start = session.sessionStartTime.map { Self.displayDate(fromUnix: $0) } ?? "—"
        let end = session.sessionEndTime.map { Self.displayDate(fromUnix: $0) } ?? "Active"
        return "\(start) → \(end)"
    }

    private func loadHistory() async {
        guard let session = appEnv.session else { return }
        guard !dateRangeInvalid else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let calendar = Calendar.current
        let rangeStart = calendar.startOfDay(for: startDate)
        let endDayStart = calendar.startOfDay(for: endDate)
        let rangeEnd = calendar.date(byAdding: DateComponents(day: 1, second: -1), to: endDayStart) ?? endDate

        let startISO = Self.apiFormatter.string(from: rangeStart)
        let stopISO = Self.apiFormatter.string(from: rangeEnd)

        do {
            async let historyTask = session.meterHistory(start: startISO, stop: stopISO)
            async let tokensTask = session.rfidTokens()
            let (fetchedHistory, tokens) = try await (historyTask, tokensTask)
            history = fetchedHistory
            var map: [String: String] = [:]
            for t in tokens {
                map[t.rfidTokenUid] = t.rfidTokenDescription
            }
            tokenDescriptions = map
        } catch {
            history = nil
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    // MARK: - Static helpers (mirror python-peblar meterhistory)

    private struct AuthTokenAggregateRow: Identifiable {
        let authToken: String?
        var id: String { authToken ?? "__none__" }
        let sessionCount: Int
        let totalEnergyMWh: Int
    }

    private static func aggregatesByAuthToken(_ history: PeblarMeterHistory) -> [AuthTokenAggregateRow] {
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
            AuthTokenAggregateRow(authToken: k, sessionCount: counts[k, default: 0], totalEnergyMWh: energies[k, default: 0])
        }
        return rows.sorted { a, b in
            if a.totalEnergyMWh != b.totalEnergyMWh {
                return a.totalEnergyMWh > b.totalEnergyMWh
            }
            return (a.authToken ?? "") < (b.authToken ?? "")
        }
    }

    private static func totalEnergyMWh(_ history: PeblarMeterHistory) -> Int {
        let sessions = history.sessions
        guard !sessions.isEmpty else { return 0 }
        let ends = sessions.compactMap(\.sessionEndEnergymWh)
        guard let maxEnd = ends.max() else { return 0 }
        let minStart = sessions.compactMap(\.sessionStartEnergymWh).min() ?? 0
        return max(0, maxEnd - minStart)
    }

    private static func sessionEnergyMWh(_ s: PeblarMeterSession) -> Int? {
        guard let end = s.sessionEndEnergymWh, let start = s.sessionStartEnergymWh else { return nil }
        return end - start
    }

    private static func formatKWh(fromMWh mWh: Int) -> String {
        String(format: "%.3f", Double(mWh) / 1_000_000.0)
    }

    private static func displayDate(fromUnix epoch: Int) -> String {
        let d = Date(timeIntervalSince1970: TimeInterval(epoch))
        return d.formatted(date: .abbreviated, time: .shortened)
    }

    private static func authLabel(token: String?, descriptions: [String: String]) -> String {
        guard let token, !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return "No authorisation token"
        }
        if let match = descriptions.first(where: { $0.key.caseInsensitiveCompare(token) == .orderedSame }),
           !match.value.isEmpty {
            return "\(match.value) (\(token))"
        }
        return token
    }

    private static func isCorruptedSession(at index: Int, history: PeblarMeterHistory) -> Bool {
        guard let flags = history.corruptedSession, index < flags.count else { return false }
        return flags[index]
    }
}
