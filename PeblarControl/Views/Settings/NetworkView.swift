import SwiftUI
import UIKit

struct NetworkView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var config: PeblarNetworkConfiguration?
    @State private var liveByInterface: [String: NetworkStatusEventData] = [:]
    @State private var revealedSecretIds: Set<String> = []
    @State private var copyPopoverId: String?
    @State private var copyCandidate: String?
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
                            LabeledContent("Preferred DNS") { valueCell(config.netMPreferredDnsServerAddr, id: "dnsPreferred") }
                            LabeledContent("Alternative DNS") { valueCell(config.netMAlternativeDnsServerAddr, id: "dnsAlternative") }
                        } else {
                            if !config.netMPreferredDnsServerAddr.isEmpty {
                                LabeledContent("Preferred DNS") { valueCell(config.netMPreferredDnsServerAddr, id: "dnsPreferred") }
                            }
                            if !config.netMAlternativeDnsServerAddr.isEmpty {
                                LabeledContent("Alternative DNS") { valueCell(config.netMAlternativeDnsServerAddr, id: "dnsAlternative") }
                            }
                        }
                    }

                    Section("Access point") {
                        LabeledContent("AP enabled") { boolCell(config.netMApEnable) }
                        let ap = addressTriple(
                            interface: .wlanAp,
                            ipv4: "",
                            netmask: "",
                            gateway: ""
                        )
                        if !ap.ipv4.isEmpty {
                            LabeledContent("IPv4 address") { valueCell(ap.ipv4, id: "apIpv4") }
                        }
                        if !ap.netmask.isEmpty {
                            LabeledContent("Netmask") { valueCell(ap.netmask, id: "apNetmask") }
                        }
                        if !ap.gateway.isEmpty {
                            LabeledContent("Gateway") { valueCell(ap.gateway, id: "apGateway") }
                        }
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
                        if !eth.ipv4.isEmpty {
                            LabeledContent("IPv4 address") { valueCell(eth.ipv4, id: "ethIpv4") }
                        }
                        if !eth.netmask.isEmpty {
                            LabeledContent("Netmask") { valueCell(eth.netmask, id: "ethNetmask") }
                        }
                        if !eth.gateway.isEmpty {
                            LabeledContent("Gateway") { valueCell(eth.gateway, id: "ethGateway") }
                        }
                    }

                    Section("WLAN") {
                        LabeledContent("Enabled") { boolCell(config.netMWlanEnable) }
                        LabeledContent("DHCP") { boolCell(config.netMWlanDhcpEnable) }
                        if !config.netMSsid.isEmpty {
                            LabeledContent("SSID") { valueCell(config.netMSsid, id: "wlanSsid") }
                        }
                        let wlan = addressTriple(
                            interface: .wlanSta,
                            ipv4: config.netMWlanIpv4Addr,
                            netmask: config.netMWlanIpv4Netmask,
                            gateway: ""
                        )
                        if !wlan.ipv4.isEmpty {
                            LabeledContent("IPv4 address") { valueCell(wlan.ipv4, id: "wlanIpv4") }
                        }
                        if !wlan.netmask.isEmpty {
                            LabeledContent("Netmask") { valueCell(wlan.netmask, id: "wlanNetmask") }
                        }
                        if !wlan.gateway.isEmpty {
                            LabeledContent("Gateway") { valueCell(wlan.gateway, id: "wlanGateway") }
                        }
                    }

                    Section("LTE") {
                        LabeledContent("Enabled") { boolCell(config.netMLteEnable) }
                        LabeledContent("Narrowband-IoT") { boolCell(config.netMLteNbIotEnable) }
                        if !config.netMLteApn.isEmpty {
                            LabeledContent("APN") { valueCell(config.netMLteApn, id: "lteApn") }
                        }
                        if !config.netMLteApnAuth.isEmpty {
                            LabeledContent("APN auth") { valueCell(config.netMLteApnAuth, id: "lteApnAuth") }
                        }
                        if !config.netMLteApnIp.isEmpty {
                            LabeledContent("APN IP type") { valueCell(config.netMLteApnIp, id: "lteApnIp") }
                        }
                        if !config.netMLteApnUser.isEmpty {
                            LabeledContent("APN user") { valueCell(config.netMLteApnUser, id: "lteApnUser") }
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
                            LabeledContent("IPv4 address") { valueCell(lte.ipv4, id: "lteIpv4") }
                        }
                        if !lte.netmask.isEmpty {
                            LabeledContent("Netmask") { valueCell(lte.netmask, id: "lteNetmask") }
                        }
                        if !lte.gateway.isEmpty {
                            LabeledContent("Gateway") { valueCell(lte.gateway, id: "lteGateway") }
                        }
                    }

                    if !config.ntpServer1.isEmpty || !config.ntpServer2.isEmpty {
                        Section("NTP") {
                            if !config.ntpServer1.isEmpty {
                                LabeledContent("Server 1") { valueCell(config.ntpServer1, id: "ntp1") }
                            }
                            if !config.ntpServer2.isEmpty {
                                LabeledContent("Server 2") { valueCell(config.ntpServer2, id: "ntp2") }
                            }
                        }
                    }

                    if !config.ocppBasicAuthPassword.isEmpty {
                        Section("OCPP") {
                            LabeledContent("Basic auth password") { secretCell(config.ocppBasicAuthPassword, id: "ocppBasicAuth") }
                        }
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
    private func valueCell(_ raw: String, id: String) -> some View {
        Text(raw.isEmpty ? "—" : raw)
            .foregroundStyle(raw.isEmpty ? .secondary : .primary)
            .multilineTextAlignment(.trailing)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .contentShape(Rectangle())
            .onLongPressGesture {
                presentCopyPopover(value: raw, id: id)
            }
            .popover(
                isPresented: copyPopoverBinding(for: id),
                attachmentAnchor: .rect(.bounds),
                arrowEdge: .trailing
            ) {
                Button {
                    UIPasteboard.general.string = copyCandidate
                    copyPopoverId = nil
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                        .padding(.horizontal, 4)
                }
                .buttonStyle(.plain)
                .padding(10)
                .presentationCompactAdaptation(.popover)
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
            .onLongPressGesture {
                presentCopyPopover(value: raw, id: id)
            }
            .popover(
                isPresented: copyPopoverBinding(for: id),
                attachmentAnchor: .rect(.bounds),
                arrowEdge: .trailing
            ) {
                Button {
                    UIPasteboard.general.string = copyCandidate
                    copyPopoverId = nil
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                        .padding(.horizontal, 4)
                }
                .buttonStyle(.plain)
                .padding(10)
                .presentationCompactAdaptation(.popover)
            }
        }
    }

    private func copyPopoverBinding(for id: String) -> Binding<Bool> {
        Binding(
            get: { copyPopoverId == id },
            set: { isPresented in
                if !isPresented, copyPopoverId == id {
                    copyPopoverId = nil
                }
            }
        )
    }

    private func presentCopyPopover(value: String, id: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        copyCandidate = value
        copyPopoverId = id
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
