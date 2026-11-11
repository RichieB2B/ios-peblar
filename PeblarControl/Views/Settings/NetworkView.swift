import SwiftUI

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
                        LabeledContent("DNS automatic") { boolCell(config.netMDnsAuto) }
                        if !config.netMDnsAuto {
                            LabeledContent("Preferred DNS") { valueCell(config.netMPreferredDnsServerAddr) }
                            LabeledContent("Alternative DNS") { valueCell(config.netMAlternativeDnsServerAddr) }
                        } else {
                            if !config.netMPreferredDnsServerAddr.isEmpty {
                                LabeledContent("Preferred DNS") { valueCell(config.netMPreferredDnsServerAddr) }
                            }
                            if !config.netMAlternativeDnsServerAddr.isEmpty {
                                LabeledContent("Alternative DNS") { valueCell(config.netMAlternativeDnsServerAddr) }
                            }
                        }
                    }

                    Section("Access point") {
                        LabeledContent("AP enabled") { boolCell(config.netMApEnable) }
                        connectedRow(for: .wlanAp)
                        let ap = addressTriple(
                            interface: .wlanAp,
                            ipv4: "",
                            netmask: "",
                            gateway: ""
                        )
                        if !ap.ipv4.isEmpty {
                            LabeledContent("IPv4 address") { valueCell(ap.ipv4) }
                        }
                        if !ap.netmask.isEmpty {
                            LabeledContent("Netmask") { valueCell(ap.netmask) }
                        }
                        if !ap.gateway.isEmpty {
                            LabeledContent("Gateway") { valueCell(ap.gateway) }
                        }
                    }

                    Section("Ethernet") {
                        LabeledContent("Enabled") { boolCell(config.netMEthEnable) }
                        connectedRow(for: .ethernet)
                        LabeledContent("DHCP") { boolCell(config.netMEthDhcpEnable) }
                        let eth = addressTriple(
                            interface: .ethernet,
                            ipv4: config.netMEthIpv4Addr,
                            netmask: config.netMEthIpv4Netmask,
                            gateway: config.netMEthGatewayAddr
                        )
                        if !eth.ipv4.isEmpty {
                            LabeledContent("IPv4 address") { valueCell(eth.ipv4) }
                        }
                        if !eth.netmask.isEmpty {
                            LabeledContent("Netmask") { valueCell(eth.netmask) }
                        }
                        if !eth.gateway.isEmpty {
                            LabeledContent("Gateway") { valueCell(eth.gateway) }
                        }
                    }

                    Section("WLAN") {
                        LabeledContent("Enabled") { boolCell(config.netMWlanEnable) }
                        connectedRow(for: .wlanSta)
                        LabeledContent("DHCP") { boolCell(config.netMWlanDhcpEnable) }
                        if !config.netMSsid.isEmpty {
                            LabeledContent("SSID") { valueCell(config.netMSsid) }
                        }
                        let wlan = addressTriple(
                            interface: .wlanSta,
                            ipv4: config.netMWlanIpv4Addr,
                            netmask: config.netMWlanIpv4Netmask,
                            gateway: ""
                        )
                        if !wlan.ipv4.isEmpty {
                            LabeledContent("IPv4 address") { valueCell(wlan.ipv4) }
                        }
                        if !wlan.netmask.isEmpty {
                            LabeledContent("Netmask") { valueCell(wlan.netmask) }
                        }
                        if !wlan.gateway.isEmpty {
                            LabeledContent("Gateway") { valueCell(wlan.gateway) }
                        }
                    }

                    Section("LTE") {
                        LabeledContent("Enabled") { boolCell(config.netMLteEnable) }
                        connectedRow(for: .lte)
                        LabeledContent("Narrowband-IoT") { boolCell(config.netMLteNbIotEnable) }
                        if !config.netMLteApn.isEmpty {
                            LabeledContent("APN") { valueCell(config.netMLteApn) }
                        }
                        if !config.netMLteApnAuth.isEmpty {
                            LabeledContent("APN auth") { valueCell(config.netMLteApnAuth) }
                        }
                        if !config.netMLteApnIp.isEmpty {
                            LabeledContent("APN IP type") { valueCell(config.netMLteApnIp) }
                        }
                        if !config.netMLteApnUser.isEmpty {
                            LabeledContent("APN user") { valueCell(config.netMLteApnUser) }
                        }
                        if !config.netMLteApnPass.isEmpty {
                            LabeledContent("APN password") { secretCell(config.netMLteApnPass, id: "lteApnPass") }
                        }
                        if !config.netMLteSimPin.isEmpty {
                            LabeledContent("SIM PIN") { secretCell(config.netMLteSimPin, id: "lteSimPin") }
                        }
                        let lte = addressTriple(
                            interface: .lte,
                            ipv4: "",
                            netmask: "",
                            gateway: ""
                        )
                        if !lte.ipv4.isEmpty {
                            LabeledContent("IPv4 address") { valueCell(lte.ipv4) }
                        }
                        if !lte.netmask.isEmpty {
                            LabeledContent("Netmask") { valueCell(lte.netmask) }
                        }
                        if !lte.gateway.isEmpty {
                            LabeledContent("Gateway") { valueCell(lte.gateway) }
                        }
                    }

                    if !config.ntpServer1.isEmpty || !config.ntpServer2.isEmpty {
                        Section("NTP") {
                            if !config.ntpServer1.isEmpty {
                                LabeledContent("Server 1") { valueCell(config.ntpServer1) }
                            }
                            if !config.ntpServer2.isEmpty {
                                LabeledContent("Server 2") { valueCell(config.ntpServer2) }
                            }
                        }
                    }

                    if let password = config.ocppBasicAuthPassword, !password.isEmpty {
                        Section("OCPP") {
                            LabeledContent("Basic auth password") { secretCell(password, id: "ocppBasicAuth") }
                        }
                    }

                    if let ipv6Disabled = config.netMIpv6Disable {
                        Section("IPv6") {
                            LabeledContent("IPv6 disabled") { boolCell(ipv6Disabled) }
                        }
                    }
                }
            } else if isLoading {
                ScrollView {
                    ProgressView("Loading network configuration…")
                        .containerRelativeFrame([.horizontal, .vertical])
                }
            } else {
                ScrollView {
                    ContentUnavailableView(
                        "No Data",
                        systemImage: "network",
                        description: Text(errorMessage ?? "Pull to refresh or tap the refresh button.")
                    )
                    .containerRelativeFrame([.horizontal, .vertical])
                }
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
        .refreshable {
            await load()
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

    /// `true` when the latest WebSocket payload for this interface has `status == "EConnected"`.
    private func isWebsocketConnected(_ interface: PeblarNetworkStatusInterface) -> Bool? {
        guard let live = liveByInterface[interface.rawValue] else { return nil }
        return live.status == "EConnected"
    }

    @ViewBuilder
    private func connectedRow(for interface: PeblarNetworkStatusInterface) -> some View {
        LabeledContent("Connected") {
            if let connected = isWebsocketConnected(interface) {
                boolCell(connected)
            } else {
                Text("—")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.trailing)
            }
        }
    }

    @ViewBuilder
    private func valueCell(_ raw: String) -> some View {
        if raw.isEmpty {
            Text("—")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
        } else {
            Text(raw)
                .multilineTextAlignment(.trailing)
                .textSelection(.enabled)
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
            .contentShape(Rectangle())
            .onTapGesture {
                revealedSecretIds.formSymmetricDifference([id])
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
