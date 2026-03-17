import SwiftUI

struct MeterView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var isLoading = false

    var body: some View {
        Group {
            if let meter = appEnv.meter {
                List {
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
            } else {
                ProgressView("Loading meter data…")
            }
        }
        .navigationTitle("Meter")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await load() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        guard let api = appEnv.apiClient else { return }
        appEnv.meter = try? await api.meter()
    }
}
