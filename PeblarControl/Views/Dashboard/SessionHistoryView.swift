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
    /// Monotonic token so a response from an earlier load (changed date range, pull during a load)
    /// can never overwrite state belonging to a newer one.
    @State private var historyLoadGeneration = 0

    private static let apiFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private var aggregates: [MeterHistoryAuthAggregate] {
        guard let history else { return [] }
        return MeterHistoryAnalytics.aggregatesByAuthToken(history)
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
                    let total = MeterHistoryAnalytics.totalEnergyMWh(history)
                    LabeledContent("Total energy (span)") {
                        Text("\(PeblarMeterNumberFormat.kWhString3(Double(total) / 1_000_000.0)) kWh")
                            .monospacedDigit()
                    }
                    LabeledContent("Sessions") {
                        Text(PeblarMeterNumberFormat.integerString(history.sessions.count))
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
                                Text(MeterHistoryAnalytics.authLabel(token: row.authToken, descriptions: tokenDescriptions))
                                    .font(.subheadline.weight(.medium))
                                HStack {
                                    Text("\(PeblarMeterNumberFormat.integerString(row.sessionCount)) session\(row.sessionCount == 1 ? "" : "s")")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Text("\(PeblarMeterNumberFormat.kWhString3(Double(row.totalEnergyMWh) / 1_000_000.0)) kWh")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    } header: {
                        Text("Energy by authorization token")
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
        .refreshable {
            await loadHistory()
        }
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
                if let mWh = MeterHistoryAnalytics.sessionEnergyMWh(session) {
                    Text("\(PeblarMeterNumberFormat.kWhString3(Double(mWh) / 1_000_000.0)) kWh")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                } else {
                    Text("—")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            Text(MeterHistoryAnalytics.authLabel(token: session.authToken, descriptions: tokenDescriptions))
                .font(.caption)
                .foregroundStyle(.secondary)
            if MeterHistoryAnalytics.isCorruptedSession(at: index, history: history) {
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

        historyLoadGeneration += 1
        let generation = historyLoadGeneration

        isLoading = true
        errorMessage = nil
        defer { if generation == historyLoadGeneration { isLoading = false } }

        let calendar = Calendar.current
        let rangeStart = calendar.startOfDay(for: startDate)
        let endDayStart = calendar.startOfDay(for: endDate)
        let rangeEnd = calendar.date(byAdding: DateComponents(day: 1, second: -1), to: endDayStart) ?? endDate

        let startISO = Self.apiFormatter.string(from: rangeStart)
        let stopISO = Self.apiFormatter.string(from: rangeEnd)

        do {
            let fetched = try await session.meterHistory(start: startISO, stop: stopISO)
            guard generation == historyLoadGeneration else { return }
            history = fetched
        } catch {
            guard generation == historyLoadGeneration else { return }
            history = nil
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }

        do {
            let tokens = try await session.rfidTokens()
            guard generation == historyLoadGeneration else { return }
            var map: [String: String] = [:]
            for t in tokens {
                map[t.rfidTokenUid] = t.rfidTokenDescription
            }
            tokenDescriptions = map
        } catch {
            guard generation == historyLoadGeneration else { return }
            tokenDescriptions = [:]
        }
    }

    private static func displayDate(fromUnix epoch: Int) -> String {
        let d = Date(timeIntervalSince1970: TimeInterval(epoch))
        return d.formatted(date: .abbreviated, time: .shortened)
    }

}
