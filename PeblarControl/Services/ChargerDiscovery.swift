import Foundation
import Network

/// Discovers Peblar chargers on the local network via mDNS/Bonjour.
/// Mirrors the CLI `scan` command which browses `_http._tcp.local.` and filters
/// for service names starting with `PBLR-`.
@MainActor
final class ChargerDiscovery: ObservableObject {

    @Published var discoveredChargers: [DiscoveredCharger] = []
    @Published var isScanning = false
    @Published var scanError: String?
    /// `true` when the scan failed because local network permission was denied.
    @Published var isPermissionDenied = false

    private var browser: NWBrowser?
    /// Short-lived UDP connection used solely to trigger the Local Network
    /// permission dialog. NWBrowser browsing `_http._tcp` doesn't always
    /// trigger it reliably; sending a UDP packet to the broadcast address does.
    private var permissionTrigger: NWConnection?

    func startScan() {
        discoveredChargers = []
        scanError = nil
        isPermissionDenied = false
        isScanning = true

        triggerLocalNetworkPermission()

        let descriptor = NWBrowser.Descriptor.bonjourWithTXTRecord(type: "_http._tcp", domain: "local.")
        let parameters = NWParameters()
        parameters.includePeerToPeer = false

        let browser = NWBrowser(for: descriptor, using: parameters)
        self.browser = browser

        browser.browseResultsChangedHandler = { [weak self] results, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                for result in results {
                    self.handleResult(result)
                }
            }
        }

        browser.stateUpdateHandler = { [weak self] state in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch state {
                case .failed(let error):
                    if case let .dns(code) = error, code == -65555 {
                        // kDNSServiceErr_NoAuth — local network permission denied.
                        self.isPermissionDenied = true
                        self.scanError = "Local network access is required to discover chargers."
                    } else {
                        self.scanError = error.localizedDescription
                    }
                    self.isScanning = false
                case .cancelled:
                    self.isScanning = false
                case .ready:
                    self.scanError = nil
                    self.isPermissionDenied = false
                default:
                    break
                }
            }
        }

        browser.start(queue: .main)
    }

    func stopScan() {
        browser?.cancel()
        browser = nil
        isScanning = false
    }

    /// Sends a single UDP packet to the local broadcast address so that iOS
    /// shows the "Local Network" permission dialog and registers the app in
    /// Settings → Privacy & Security → Local Network.
    private func triggerLocalNetworkPermission() {
        permissionTrigger?.cancel()
        let conn = NWConnection(host: "255.255.255.255", port: 9, using: .udp)
        permissionTrigger = conn
        conn.stateUpdateHandler = { [weak self] _ in
            // Cancel after a short delay — we only need the connection attempt.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self?.permissionTrigger?.cancel()
                self?.permissionTrigger = nil
            }
        }
        conn.start(queue: .main)
    }

    private func handleResult(_ result: NWBrowser.Result) {
        guard case let .service(name, _, _, _) = result.endpoint else { return }
        guard name.uppercased().hasPrefix("PBLR-") else { return }

        // The mDNS hostname for a Peblar charger is the service name + ".local"
        // (must match `hostname` when deduplicating — `name` alone is not the same string).
        let hostname = "\(name).local"
        guard !discoveredChargers.contains(where: { $0.hostname == hostname }) else { return }

        // Extract TXT record fields.
        // NWTXTRecord.dictionary is [String: Substring?]; subscript returns
        // Substring?? (outer optional = key present, inner = value present).
        // flatMap({ $0 }) flattens to Substring?, then map(String.init) lifts to String?.
        var serialNumber = name
        var softwareVersion = "Unknown"
        if case let .bonjour(txtRecord) = result.metadata {
            if let sn = txtRecord.dictionary["sn"].flatMap({ $0 }).map({ String($0) }) {
                serialNumber = sn
            }
            if let ver = txtRecord.dictionary["version"].flatMap({ $0 }).map({ String($0) }) {
                softwareVersion = ver
            }
        }

        let charger = DiscoveredCharger(
            hostname: hostname,
            addresses: [hostname],
            serialNumber: serialNumber,
            softwareVersion: softwareVersion
        )
        discoveredChargers.append(charger)
    }
}
