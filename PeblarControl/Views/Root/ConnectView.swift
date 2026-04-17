import SwiftUI
import UIKit

struct ConnectView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @FocusState private var focusedField: Field?
    @State private var host = ""
    @State private var password = ""
    @State private var showScanSheet = false
    @State private var showSupportSheet = false
    @StateObject private var discovery = ChargerDiscovery()

    private enum Field {
        case host
        case password
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                PeblarConnectHeaderView()

                // Form
                Form {
                    Section("Charger") {
                        HStack {
                            TextField("IP address or hostname", text: $host)
                                .keyboardType(.URL)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                                .focused($focusedField, equals: .host)
                            Button {
                                focusedField = nil
                                showScanSheet = true
                            } label: {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }

                    Section("Authentication") {
                        SecureField("Password", text: $password)
                            .focused($focusedField, equals: .password)
                    }

                    if let error = appEnv.connectionError {
                        Section {
                            Label(error, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                                .font(.footnote)
                        }
                    }

                    Section {
                        Button {
                            focusedField = nil
                            Task { await appEnv.connect(host: host, password: password) }
                        } label: {
                            HStack {
                                Spacer()
                                if appEnv.isConnecting {
                                    ProgressView()
                                        .padding(.trailing, 8)
                                }
                                Text(appEnv.isConnecting ? "Connecting…" : "Connect")
                                    .bold()
                                Spacer()
                            }
                        }
                        .disabled(host.isEmpty || password.isEmpty || appEnv.isConnecting)
                    }

                    Section {
                        Button {
                            focusedField = nil
                            appEnv.enterDemoMode()
                        } label: {
                            Label("Try Demo Mode", systemImage: "play.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                    } footer: {
                        Text("Explore the app with simulated charger data — no real charger needed.")
                    }

                    Section {
                        Button {
                            focusedField = nil
                            showSupportSheet = true
                        } label: {
                            Label("Support", systemImage: "envelope.open.fill")
                                .frame(maxWidth: .infinity)
                        }
                    } footer: {
                        Text("Email application logs and an optional message to the developer.")
                    }
                }
            }
            .navigationTitle("")
            .navigationBarHidden(true)
            .sheet(isPresented: $showScanSheet) {
                ScanView(discovery: discovery) { charger in
                    host = charger.primaryAddress
                    showScanSheet = false
                }
            }
            .sheet(isPresented: $showSupportSheet) {
                NavigationStack {
                    SupportView(onBack: { showSupportSheet = false })
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button(String(localized: "Done")) {
                                    showSupportSheet = false
                                }
                            }
                        }
                }
            }
        }
    }
}

// MARK: - Scan Sheet

struct ScanView: View {

    @ObservedObject var discovery: ChargerDiscovery
    let onSelect: (DiscoveredCharger) -> Void
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isManualHostFocused: Bool

    @State private var manualHost = ""

    var body: some View {
        NavigationStack {
            List {
                // ── Discovered chargers ──────────────────────────────────
                Section {
                    if discovery.discoveredChargers.isEmpty {
                        if discovery.isScanning {
                            HStack(spacing: 12) {
                                ProgressView()
                                Text("Scanning…")
                                    .foregroundStyle(.secondary)
                            }
                        } else if discovery.isPermissionDenied {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Local network access denied", systemImage: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                    .font(.subheadline.bold())
                                Text(String(format: String(localized: String.LocalizationValue("Allow %@ to access your local network in Settings to discover chargers automatically.")), locale: .current, AppDisplayName.localized))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Button {
                                    if let url = URL(string: UIApplication.openSettingsURLString) {
                                        UIApplication.shared.open(url)
                                    }
                                } label: {
                                    Label("Open Settings", systemImage: "gear")
                                        .font(.subheadline)
                                }
                                .buttonStyle(.bordered)
                                .padding(.top, 2)
                            }
                            .padding(.vertical, 4)
                        } else if let error = discovery.scanError {
                            Label(error, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                                .font(.caption)
                        } else {
                            Label("No chargers found on this network", systemImage: "wifi.slash")
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                        }
                    } else {
                        ForEach(discovery.discoveredChargers) { charger in
                            Button {
                                onSelect(charger)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(charger.hostname)
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Text(charger.addresses.joined(separator: ", "))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    HStack {
                                        Text("S/N: \(charger.serialNumber)")
                                        Spacer()
                                        Text("v\(charger.softwareVersion)")
                                    }
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Discovered on this network")
                } footer: {
                    if discovery.isScanning {
                        Text("Make sure your iPhone is on the same Wi-Fi network as the charger.")
                    }
                }

                // ── Manual entry ─────────────────────────────────────────
                Section {
                    TextField("e.g. 192.168.1.100 or PBLR-123456.local", text: $manualHost)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .focused($isManualHostFocused)

                    Button {
                        let trimmed = manualHost.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        let manual = DiscoveredCharger(
                            hostname: trimmed,
                            addresses: [trimmed],
                            serialNumber: "–",
                            softwareVersion: "–"
                        )
                        isManualHostFocused = false
                        onSelect(manual)
                    } label: {
                        Label("Use this address", systemImage: "arrow.right.circle.fill")
                    }
                    .disabled(manualHost.trimmingCharacters(in: .whitespaces).isEmpty)
                } header: {
                    Text("Enter IP address manually")
                } footer: {
                    Text("Use an IP address (e.g. 192.168.1.100) or the mDNS hostname (e.g. PBLR-123456.local) if automatic discovery didn't find your charger.")
                }
            }
            .navigationTitle("Find Charger")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        isManualHostFocused = false
                        dismiss()
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    if discovery.isScanning {
                        Button("Stop") { discovery.stopScan() }
                    } else {
                        Button("Scan Again") { discovery.startScan() }
                    }
                }
            }
            .onChange(of: isManualHostFocused) { _, isFocused in
                if isFocused {
                    discovery.stopScan()
                } else if !discovery.isScanning {
                    discovery.startScan()
                }
            }
            .onAppear { discovery.startScan() }
            .onDisappear { discovery.stopScan() }
        }
    }
}
