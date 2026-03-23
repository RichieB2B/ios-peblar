import SwiftUI
import UIKit

struct NetworkView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var config: PeblarNetworkConfiguration?
    @State private var liveByInterface: [String: NetworkStatusEventData] = [:]
    @State private var revealedSecretIds: Set<String> = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if let config {
                List {
                    if let errorMessage {
                        Section {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                    Section("DNS") {
                        LabeledContent("Preferred DNS") { valueCell(config.netMPreferredDnsServerAddr) }
                        LabeledContent("Alternative DNS") { valueCell(config.netMAlternativeDnsServerAddr) }
                        LabeledContent("DNS automatic") { boolCell(config.netMDnsAuto) }
                    }

                    Section("Access point") {
                        LabeledContent("AP enabled") { boolCell(config.netMApEnable) }
                        let ap = addressTriple(
                            interface: .wlanAp,
                            ipv4: "",
                            netmask: "",
                            gateway: ""
                        )
                        LabeledContent("IPv4 address") { valueCell(ap.ipv4) }
                        LabeledContent("Netmask") { valueCell(ap.netmask) }
                        LabeledContent("Gateway") { valueCell(ap.gateway) }
                    }

                    Section("Ethernet") {
                        LabeledContent("Enabled") { boolCell(config.netMEthEnable) }
                        LabeledContent("DHCP") { boolCell(config.netMEthDhcpEnable) }
                        let eth = addressTriple(
                            interface: .ethernet,
                            ipv4: config.netMEthIpv4Addr,
                            netmask: config.netMEthIpv4Netmask,
                            gateway: config.netMEthGatewayAddr
                        )
                        LabeledContent("IPv4 address") { valueCell(eth.ipv4) }
                        LabeledContent("Netmask") { valueCell(eth.netmask) }
                        LabeledContent("Gateway") { valueCell(eth.gateway) }
                    }

                    Section("WLAN") {
                        LabeledContent("Enabled") { boolCell(config.netMWlanEnable) }
                        LabeledContent("DHCP") { boolCell(config.netMWlanDhcpEnable) }
                        LabeledContent("SSID") { valueCell(config.netMSsid) }
                        let wlan = addressTriple(
                            interface: .wlanSta,
                            ipv4: config.netMWlanIpv4Addr,
                            netmask: config.netMWlanIpv4Netmask,
                            gateway: ""
                        )
                        LabeledContent("IPv4 address") { valueCell(wlan.ipv4) }
                        LabeledContent("Netmask") { valueCell(wlan.netmask) }
                        LabeledContent("Gateway") { valueCell(wlan.gateway) }
                    }

                    Section("LTE") {
                        LabeledContent("Enabled") { boolCell(config.netMLteEnable) }
                        LabeledContent("Narrowband-IoT") { boolCell(config.netMLteNbIotEnable) }
                        LabeledContent("APN") { valueCell(config.netMLteApn) }
                        LabeledContent("APN auth") { valueCell(config.netMLteApnAuth) }
                        LabeledContent("APN IP type") { valueCell(config.netMLteApnIp) }
                        LabeledContent("APN user") { valueCell(config.netMLteApnUser) }
                        LabeledContent("APN password") { secretCell(config.netMLteApnPass, id: "lteApnPass") }
                        LabeledContent("SIM PIN") { secretCell(config.netMLteSimPin, id: "lteSimPin") }
                        let lte = addressTriple(
                            interface: .lte,
                            ipv4: "",
                            netmask: "",
                            gateway: ""
                        )
                        LabeledContent("IPv4 address") { valueCell(lte.ipv4) }
                        LabeledContent("Netmask") { valueCell(lte.netmask) }
                        LabeledContent("Gateway") { valueCell(lte.gateway) }
                    }

                    Section("NTP") {
                        LabeledContent("Server 1") { valueCell(config.ntpServer1) }
                        LabeledContent("Server 2") { valueCell(config.ntpServer2) }
                    }

                    Section("OCPP") {
                        LabeledContent("Basic auth password") { secretCell(config.ocppBasicAuthPassword, id: "ocppBasicAuth") }
                    }
                }
            } else if isLoading {
                ProgressView("Loading network configuration…")
            } else {
                ContentUnavailableView(
                    "No Data",
                    systemImage: "network",
                    description: Text(errorMessage ?? "Pull to refresh or tap the refresh button.")
                )
            }
        }
        .navigationTitle("Network")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await load() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task { await load() }
        .task(id: "\(appEnv.currentHost)_\(config != nil ? "1" : "0")") {
            guard config != nil else { return }
            let host = appEnv.currentHost
            for await event in PeblarNetworkStatusWebSocket.events(host: host) {
                guard event.type == "event" else { continue }
                await MainActor.run {
                    liveByInterface[event.data.interface] = event.data
                }
            }
        }
    }

    /// When the WebSocket has `netProperties` for this interface, use it; otherwise use REST `config` strings.
    private func addressTriple(
        interface: PeblarNetworkStatusInterface,
        ipv4: String,
        netmask: String,
        gateway: String
    ) -> (ipv4: String, netmask: String, gateway: String) {
        guard let live = liveByInterface[interface.rawValue], let p = live.netProperties else {
            return (ipv4, netmask, gateway)
        }
        return (p.ipv4Addr, p.ipv4Netmask, p.gateway)
    }

    @ViewBuilder
    private func valueCell(_ raw: String) -> some View {
        Text(raw.isEmpty ? "—" : raw)
            .foregroundStyle(raw.isEmpty ? .secondary : .primary)
            .multilineTextAlignment(.trailing)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .contentShape(Rectangle())
            .contextMenu {
                Button {
                    UIPasteboard.general.string = raw
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                }
                .disabled(raw.isEmpty)
            }
    }

    @ViewBuilder
    private func boolCell(_ value: Bool) -> some View {
        Text(value ? "Yes" : "No")
            .foregroundStyle(value ? .primary : .secondary)
    }

    @ViewBuilder
    private func secretCell(_ raw: String, id: String) -> some View {
        if raw.isEmpty {
            Text("—").foregroundStyle(.secondary)
        } else {
            let revealed = revealedSecretIds.contains(id)
            Button {
                revealedSecretIds.formSymmetricDifference([id])
            } label: {
                Group {
                    if revealed {
                        Text(raw)
                            .font(.body.monospaced())
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.trailing)
                            .textSelection(.enabled)
                    } else {
                        Text("••••••")
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .buttonStyle(.plain)
            .contextMenu {
                Button {
                    UIPasteboard.general.string = raw
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                }
            }
        }
    }

    private func load() async {
        guard let session = appEnv.session else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            config = try await session.networkConfiguration()
            liveByInterface = [:]
            revealedSecretIds = []
            errorMessage = nil
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
