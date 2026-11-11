import SwiftUI

struct SystemStatusView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var loadError: String?
    @State private var networkStatusLive: [String: NetworkStatusEventData] = [:]

    private var uptimeString: String {
        guard let uptime = appEnv.system?.uptime else { return "–" }
        let d = uptime / 86_400
        let h = (uptime % 86_400) / 3600
        let m = (uptime % 3600) / 60
        let s = uptime % 60
        let hms = String(format: "%02d:%02d:%02d", h, m, s)
        if d > 0 {
            return "\(d)d \(hms)"
        }
        return hms
    }

    /// From WebSocket `/network/status`; `nil` until an Ethernet payload arrives.
    private var ethernetConnectivityString: String {
        guard let live = networkStatusLive[PeblarNetworkStatusInterface.ethernet.rawValue] else {
            return "—"
        }
        return live.status == "EConnected" ? "Connected" : "Not connected"
    }

    var body: some View {
        Group {
            if let system = appEnv.system {
                List {
                    if let err = loadError {
                        LoadErrorCallout(message: err) {
                            Task { await load() }
                        }
                    }
                    Section("Status") {
                        let errorCodes = system.displayedActiveErrorCodes
                        let errorCodeStrings = errorCodes.map(String.init)
                        LabeledContent("Errors", value: errorCodeStrings.isEmpty ? "None" : "")
                        if !errorCodes.isEmpty {
                            ForEach(errorCodes, id: \.self) { code in
                                Label {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(verbatim: String(code))
                                            .foregroundStyle(.red)
                                        Text(appEnv.systemStatusWarningLabels.label(for: code) ?? "Unknown error")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                } icon: {
                                    Image(systemName: "exclamationmark.octagon.fill")
                                        .foregroundStyle(.red)
                                }
                            }
                        }
                        let warningCodes = system.activeWarningCodes
                        let warningCodeStrings = warningCodes.map(String.init)
                        LabeledContent("Warnings", value: warningCodeStrings.isEmpty ? "None" : "")
                        if !warningCodes.isEmpty {
                            ForEach(warningCodes, id: \.self) { code in
                                Label {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(verbatim: String(code))
                                            .foregroundStyle(.orange)
                                        Text(appEnv.systemStatusWarningLabels.label(for: code) ?? "Unknown warning")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                } icon: {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundStyle(.orange)
                                }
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
                        LabeledContent("Ethernet", value: ethernetConnectivityString)
                        LabeledContent("WLAN", value: system.wlanSignalStrength.map { "\($0) dBm" } ?? "Not connected")
                        LabeledContent("Cellular", value: system.cellularSignalStrength.map { "\($0) dBm" } ?? "Not connected")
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
                    ProgressView("Loading system status…")
                        .containerRelativeFrame([.horizontal, .vertical])
                }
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
        .refreshable {
            await load()
        }
        .task { await load() }
        .task(id: appEnv.currentHost) {
            networkStatusLive = [:]
            guard appEnv.isConnected, !appEnv.isDemoMode, !appEnv.currentHost.isEmpty else { return }
            let host = appEnv.currentHost
            for await event in PeblarNetworkStatusWebSocket.events(host: host) {
                guard event.type == "event" else { continue }
                await MainActor.run {
                    networkStatusLive[event.data.interface] = event.data
                }
            }
        }
    }

    private func load() async {
        guard let api = appEnv.apiClient else { return }
        do {
            appEnv.system = try await api.system()
            loadError = nil
        } catch {
            PeblarErrorPresentation.log(error, context: "SystemStatusView.load")
            loadError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }
}
