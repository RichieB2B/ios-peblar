import SwiftUI

struct ConnectView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var host = ""
    @State private var password = ""
    @State private var showScanSheet = false
    @StateObject private var discovery = ChargerDiscovery()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 12) {
                    Image(systemName: "ev.charger.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(.green)
                        .padding(.top, 40)

                    Text("Peblar Control")
                        .font(.largeTitle.bold())

                    Text("Connect to your Peblar EV charger")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 40)

                // Form
                Form {
                    Section("Charger") {
                        HStack {
                            TextField("IP address or hostname", text: $host)
                                .keyboardType(.URL)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                            Button {
                                showScanSheet = true
                            } label: {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }

                    Section("Authentication") {
                        SecureField("Password", text: $password)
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
        }
    }
}

// MARK: - Scan Sheet

struct ScanView: View {

    @ObservedObject var discovery: ChargerDiscovery
    let onSelect: (DiscoveredCharger) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if discovery.discoveredChargers.isEmpty {
                    VStack(spacing: 16) {
                        if discovery.isScanning {
                            ProgressView()
                            Text("Scanning for Peblar chargers…")
                                .foregroundStyle(.secondary)
                            Text("Make sure you are on the same Wi-Fi network as your charger.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        } else if let error = discovery.scanError {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(.orange)
                            Text(error)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        } else {
                            Image(systemName: "wifi.slash")
                                .font(.system(size: 48))
                                .foregroundStyle(.secondary)
                            Text("No chargers found")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(discovery.discoveredChargers) { charger in
                        Button {
                            onSelect(charger)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(charger.hostname)
                                    .font(.headline)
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
            }
            .navigationTitle("Scan for Chargers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    if discovery.isScanning {
                        Button("Stop") { discovery.stopScan() }
                    } else {
                        Button("Scan") { discovery.startScan() }
                    }
                }
            }
            .onAppear { discovery.startScan() }
            .onDisappear { discovery.stopScan() }
        }
    }
}
