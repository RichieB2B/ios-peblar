import Combine
import SwiftUI

struct MeterView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var refreshState = RefreshState()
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
                        LabeledContent("Session energy", value: formatEnergyKWh(meter.energySessionKWh))
                        LabeledContent("Total energy", value: formatEnergyKWh(meter.energyTotalKWh))
                    }

                    Section("Power") {
                        LabeledContent("Total power", value: formatWatts(meter.powerTotal))
                        LabeledContent("Phase 1", value: formatWatts(meter.powerPhase1))
                        LabeledContent("Phase 2", value: formatWatts(meter.powerPhase2))
                        LabeledContent("Phase 3", value: formatWatts(meter.powerPhase3))
                    }

                    Section("Current") {
                        LabeledContent("Total current", value: formatAmps(meter.totalCurrentAmps))
                        LabeledContent("Phase 1", value: formatAmps(Double(meter.currentPhase1) / 1000))
                        LabeledContent("Phase 2", value: formatAmps(Double(meter.currentPhase2) / 1000))
                        LabeledContent("Phase 3", value: formatAmps(Double(meter.currentPhase3) / 1000))
                    }

                    Section("Voltage") {
                        LabeledContent("Phase 1", value: meter.voltagePhase1.map(formatVolts) ?? "—")
                        LabeledContent("Phase 2", value: meter.voltagePhase2.map(formatVolts) ?? "—")
                        LabeledContent("Phase 3", value: meter.voltagePhase3.map(formatVolts) ?? "—")
                    }
                }
            } else if let err = loadError {
                List {
                    LoadErrorCallout(message: err) {
                        Task { await load() }
                    }
                }
            } else {
                ScrollView {
                    ProgressView("Loading meter data…")
                        .containerRelativeFrame([.horizontal, .vertical])
                }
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
        .refreshable {
            await load()
        }
        .task {
            await load()
        }
        .onReceive(Timer.publish(every: PeblarPollingInterval.seconds, tolerance: 0.5, on: .main, in: .common).autoconnect()) { _ in
            Task { await load() }
        }
        .onDisappear {
            appEnv.endDashboardAutoRefreshPause()
        }
    }

    private func formatEnergyKWh(_ kWh: Double) -> String {
        "\(PeblarMeterNumberFormat.kWhString3(kWh)) kWh"
    }

    private func formatWatts(_ watts: Int) -> String {
        "\(PeblarMeterNumberFormat.wattsString(watts)) W"
    }

    private func formatAmps(_ amps: Double) -> String {
        "\(PeblarMeterNumberFormat.ampsString3(amps)) A"
    }

    private func formatVolts(_ volts: Int) -> String {
        "\(PeblarMeterNumberFormat.voltsString(volts)) V"
    }

    private func load() async {
        await refreshState.refresh { await fetchMeter() }
    }

    private func fetchMeter() async {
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

}
