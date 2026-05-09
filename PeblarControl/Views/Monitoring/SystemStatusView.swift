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
                                Label("\(code)", systemImage: "exclamationmark.triangle.fill")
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
