import Foundation
import Network

/// Discovers Peblar chargers on the local network via mDNS/Bonjour.
/// Browses `_pblr._tcp` (Peblar REST API, firmware 1.8+) and legacy `_http._tcp`.
/// Legacy `_http._tcp` hits are restricted to instance names starting with `PBLR-`.
/// Results are merged and deduplicated by hostname, matching python-peblar scan behavior.
@MainActor
final class ChargerDiscovery: ObservableObject {

    @Published var discoveredChargers: [DiscoveredCharger] = []
    @Published var isScanning = false
    @Published var scanError: String?
    /// `true` when the scan failed because local network permission was denied.
    @Published var isPermissionDenied = false

    private var browsers: [NWBrowser] = []
    /// Hostnames without trailing dots — same charger can appear on both `_pblr._tcp` and `_http._tcp`.
    private var seenHostnames: Set<String> = []
    /// Tracks whether any browser has entered the `.failed` state so that a subsequent
    /// `.ready` from the other browser does not accidentally clear the error.
    private var hasBrowserFailure = false
    /// Short-lived UDP connection used solely to trigger the Local Network
    /// permission dialog. NWBrowser browsing Bonjour doesn't always
    /// trigger it reliably; sending a UDP packet to the broadcast address does.
    private var permissionTrigger: NWConnection?

    func startScan() {
        discoveredChargers = []
        seenHostnames.removeAll()
        hasBrowserFailure = false
        scanError = nil
        isPermissionDenied = false
        isScanning = true

        triggerLocalNetworkPermission()

        cancelBrowsers()

        let parameters = NWParameters()
        parameters.includePeerToPeer = false

        for serviceType in ["_pblr._tcp", "_http._tcp"] {
            let descriptor = NWBrowser.Descriptor.bonjourWithTXTRecord(type: serviceType, domain: "local.")
            let browser = NWBrowser(for: descriptor, using: parameters)
            browsers.append(browser)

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
                    self?.handleBrowserState(state)
                }
            }

            browser.start(queue: .main)
        }
    }

    func stopScan() {
        cancelBrowsers()
        isScanning = false
    }

    private func cancelBrowsers() {
        for browser in browsers {
            browser.cancel()
        }
        browsers.removeAll()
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
        guard case let .service(name, type, _, _) = result.endpoint else { return }

        let typeLower = type.lowercased()
        let isHttp = typeLower.contains("_http._tcp")
        let isPblr = typeLower.contains("_pblr._tcp")
        guard isHttp || isPblr else { return }

        // `_pblr._tcp` is Peblar-specific (firmware 1.8+), no extra filtering.
        // `_http._tcp` is generic; only accept chargers with PBLR- instance names.
        if isHttp && !name.uppercased().hasPrefix("PBLR-") { return }

        let hostname = canonicalHostname(fromInstanceName: name)
        guard !seenHostnames.contains(hostname) else { return }
        seenHostnames.insert(hostname)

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

    /// Normalized host for deduplication (trailing dots removed), e.g. `PBLR-123.local`.
    private func canonicalHostname(fromInstanceName name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let withLocal: String
        if trimmed.lowercased().hasSuffix(".local") {
            withLocal = trimmed
        } else {
            withLocal = "\(trimmed).local"
        }
        var host = withLocal
        while host.last == "." {
            host.removeLast()
        }
        return host
    }

    private func handleBrowserState(_ state: NWBrowser.State) {
        switch state {
        case .failed(let error):
            hasBrowserFailure = true
            cancelBrowsers()
            if case let .dns(code) = error, code == -65555 {
                isPermissionDenied = true
                scanError = "Local network access is required to discover chargers."
            } else {
                scanError = error.localizedDescription
            }
            isScanning = false
        case .cancelled:
            isScanning = false
        case .ready:
            if !hasBrowserFailure {
                scanError = nil
                isPermissionDenied = false
            }
        default:
            break
        }
    }
}
