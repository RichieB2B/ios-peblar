import SwiftUI

struct MeterView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var refreshTimer: Timer?
    @State private var lastRefresh: Date?
    @State private var loadError: String?

    var body: some View {
        Group {
            if let meter = appEnv.meter {
                List {
                    if let err = loadError {
                        LoadErrorCallout(message: err) {
                            Task { await load() }
                        }
                    }
                    Section("Energy") {
                        LabeledContent("Session energy", value: String(format: "%.3f kWh", meter.energySessionKWh))
                        LabeledContent("Total energy", value: String(format: "%.3f kWh", meter.energyTotalKWh))
                    }

                    Section("Power") {
                        LabeledContent("Total power", value: "\(meter.powerTotal) W")
                        LabeledContent("Phase 1", value: "\(meter.powerPhase1) W")
                        LabeledContent("Phase 2", value: "\(meter.powerPhase2) W")
                        LabeledContent("Phase 3", value: "\(meter.powerPhase3) W")
                    }

                    Section("Current") {
                        LabeledContent("Total current", value: String(format: "%.3f A", meter.totalCurrentAmps))
                        LabeledContent("Phase 1", value: String(format: "%.3f A", Double(meter.currentPhase1) / 1000))
                        LabeledContent("Phase 2", value: String(format: "%.3f A", Double(meter.currentPhase2) / 1000))
                        LabeledContent("Phase 3", value: String(format: "%.3f A", Double(meter.currentPhase3) / 1000))
                    }

                    Section("Voltage") {
                        LabeledContent("Phase 1", value: "\(meter.voltagePhase1 ?? 0) V")
                        LabeledContent("Phase 2", value: "\(meter.voltagePhase2 ?? 0) V")
                        LabeledContent("Phase 3", value: "\(meter.voltagePhase3 ?? 0) V")
                    }
                }
            } else if let err = loadError {
                List {
                    LoadErrorCallout(message: err) {
                        Task { await load() }
                    }
                }
            } else {
                ProgressView("Loading meter data…")
            }
        }
        .navigationTitle("Meter")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 4) {
                    if let last = lastRefresh {
                        Text(last, format: .dateTime.hour().minute().second())
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        Task { await load() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
        }
        .onAppear {
            appEnv.beginDashboardAutoRefreshPause()
        }
        .task {
            await load()
            startAutoRefresh()
        }
        .onDisappear {
            stopAutoRefresh()
            appEnv.endDashboardAutoRefreshPause()
        }
    }

    private func load() async {
        guard let api = appEnv.apiClient else { return }
        do {
            appEnv.meter = try await api.meter()
            loadError = nil
            lastRefresh = Date()
        } catch {
            PeblarErrorPresentation.log(error, context: "MeterView.load")
            loadError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }

    private func startAutoRefresh() {
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in
            Task { @MainActor in await load() }
        }
    }

    private func stopAutoRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }
}
