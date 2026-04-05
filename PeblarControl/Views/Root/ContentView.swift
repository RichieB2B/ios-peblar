import SwiftUI

struct ContentView: View {

    @Environment(AppEnvironment.self) private var appEnv

    var body: some View {
        if appEnv.isConnected {
            MainTabView()
        } else {
            ConnectView()
        }
    }
}

private enum MainTab: Hashable {
    case dashboard
    case control
    case settings
    case support
}

struct MainTabView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var selectedTab: MainTab = .dashboard

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                DashboardView()
            }
            .tabItem {
                Label("Dashboard", systemImage: "gauge.with.dots.needle.bottom.50percent")
            }
            .tag(MainTab.dashboard)

            NavigationStack {
                ControlView()
            }
            .tabItem {
                Label("Control", systemImage: "bolt.fill")
            }
            .tag(MainTab.control)

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
            .tag(MainTab.settings)

            NavigationStack {
                SupportView(onBack: { selectedTab = .dashboard })
            }
            .tabItem {
                Label("Support", systemImage: "envelope.open.fill")
            }
            .tag(MainTab.support)
        }
    }
}

// MARK: - Control Tab Root

struct ControlView: View {
    var body: some View {
        List {
            Section("Active Control") {
                NavigationLink { SmartChargingView() } label: {
                    Label("Smart Charging", systemImage: "sun.and.horizon.fill")
                }
                NavigationLink { EVControlView() } label: {
                    Label("EV Interface Control", systemImage: "ev.plug.ac.type.2.fill")
                }
            }
            Section("Live Monitoring") {
                NavigationLink { MeterView() } label: {
                    Label("Meter", systemImage: "bolt.fill")
                }
                NavigationLink { EVInterfaceView() } label: {
                    Label("EV Interface Status", systemImage: "car.fill")
                }
                NavigationLink { SystemStatusView() } label: {
                    Label("System Status", systemImage: "server.rack")
                }
                NavigationLink { HealthView() } label: {
                    Label("API Health", systemImage: "heart.fill")
                }
            }
        }
        .navigationTitle("Control")
    }
}

// MARK: - Settings Tab Root

struct SettingsView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var showRebootConfirm = false

    var body: some View {
        List {
            Section("Information") {
                NavigationLink { SystemInfoView() } label: {
                    Label("System Info", systemImage: "info.circle.fill")
                }
                NavigationLink { NetworkView() } label: {
                    Label("Network", systemImage: "wifi.circle.fill")
                }
                NavigationLink { VersionsView() } label: {
                    Label("Versions & Updates", systemImage: "arrow.triangle.2.circlepath")
                }
                NavigationLink { UserConfigView() } label: {
                    Label("User Configuration", systemImage: "slider.horizontal.3")
                }
            }

            Section("APIs") {
                NavigationLink { RESTAPIView() } label: {
                    Label("Local REST API", systemImage: "network")
                }
                NavigationLink { ModbusView() } label: {
                    Label("Modbus API", systemImage: "cable.connector")
                }
            }

            Section("Access Control") {
                NavigationLink { RFIDTokensView() } label: {
                    Label("RFID Tokens", systemImage: "person.badge.key.fill")
                }
            }

            Section("Device") {
                Button {
                    Task { try? await appEnv.session?.identify() }
                } label: {
                    Label("Identify (Flash LEDs)", systemImage: "light.beacon.max.fill")
                }

                Button(role: .destructive) {
                    showRebootConfirm = true
                } label: {
                    Label("Reboot Charger", systemImage: "power.circle.fill")
                }
            }

            Section {
                Button(role: .destructive) {
                    appEnv.disconnect()
                } label: {
                    Label("Disconnect", systemImage: "arrow.backward.circle.fill")
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Settings")
        .alert("Reboot Charger?", isPresented: $showRebootConfirm) {
            Button("Reboot", role: .destructive) {
                Task { try? await appEnv.session?.reboot() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The charger will restart. Active charging sessions will be interrupted.")
        }
    }
}
