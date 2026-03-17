import SwiftUI

struct SystemStatusView: View {

    @Environment(AppEnvironment.self) private var appEnv

    private var uptimeString: String {
        guard let uptime = appEnv.system?.uptime else { return "–" }
        let h = uptime / 3600, m = (uptime % 3600) / 60, s = uptime % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }

    var body: some View {
        Group {
            if let system = appEnv.system {
                List {
                    Section("Status") {
                        if system.activeErrorCodes.isEmpty {
                            LabeledContent("Errors", value: "None")
                        } else {
                            ForEach(system.activeErrorCodes, id: \.self) { code in
                                Label(code, systemImage: "exclamationmark.octagon.fill")
                                    .foregroundStyle(.red)
                            }
                        }
                        if system.activeWarningCodes.isEmpty {
                            LabeledContent("Warnings", value: "None")
                        } else {
                            ForEach(system.activeWarningCodes, id: \.self) { code in
                                Label(code, systemImage: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                            }
                        }
                    }

                    Section("Charging") {
                        LabeledContent("Phase count", value: "\(system.phaseCount)")
                        LabeledContent("Single-phase override", value: system.forceSinglePhaseAllowed ? "Allowed" : "Not allowed")
                    }

                    Section("Firmware") {
                        LabeledContent("Version", value: system.firmwareVersion)
                        LabeledContent("Serial number", value: system.productSerialNumber)
                        LabeledContent("Part number", value: system.productPartNumber)
                    }

                    Section("Connectivity") {
                        LabeledContent("Uptime", value: uptimeString)
                        LabeledContent("WLAN", value: system.wlanSignalStrength.map { "\($0) dBm" } ?? "Not connected")
                        LabeledContent("Cellular", value: system.cellularSignalStrength.map { "\($0) dBm" } ?? "Not connected")
                    }
                }
            } else {
                ProgressView("Loading system status…")
            }
        }
        .navigationTitle("System Status")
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
        appEnv.system = try? await api.system()
    }
}
