import Combine
import PeblarModels
import SwiftUI

struct DashboardView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var refreshState = RefreshState()
    @State private var lastRefresh: Date?
    @State private var showWebInterface = false
    @State private var isPreparingWebInterface = false
    @State private var webAuthAlertMessage: String?
    @State private var networkStatusLive: [String: NetworkStatusEventData] = [:]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let err = appEnv.dashboardRefreshError {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(err, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                        Button("Retry") {
                            Task { await refresh() }
                        }
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                }

                // EV Connection Status Card (detail link + charge toggle are inside the card)
                EVStatusCard()

                // Power / Meter Summary Card
                NavigationLink { MeterView() } label: {
                    MeterSummaryCard()
                }
                .buttonStyle(.plain)

                // Errors & Warnings Card
                if let system = appEnv.system,
                   (!system.displayedActiveErrorCodes.isEmpty || !system.activeWarningCodes.isEmpty) {
                    NavigationLink { SystemStatusView() } label: {
                        AlertsCard(system: system, warningLabels: appEnv.systemStatusWarningLabels)
                    }
                    .buttonStyle(.plain)
                }

                // Signal & Uptime Card
                if let system = appEnv.system {
                    SystemSummaryCard(
                        system: system,
                        ethernetWebsocketConnected: ethernetWebsocketConnected
                    )
                }

                NavigationLink {
                    SessionHistoryView()
                } label: {
                    Label("Session history", systemImage: "clock.arrow.circlepath")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button {
                    if appEnv.isDemoMode {
                        webAuthAlertMessage = "The web interface is not available in demo mode."
                    } else {
                        Task {
                            isPreparingWebInterface = true
                            webAuthAlertMessage = nil
                            do {
                                try await appEnv.ensureAuthenticationValidForWebInterface()
                                showWebInterface = true
                            } catch {
                                PeblarErrorPresentation.log(error, context: "webInterface.ensureAuth")
                                webAuthAlertMessage = PeblarErrorPresentation.userFacingMessage(for: error)
                            }
                            isPreparingWebInterface = false
                        }
                    }
                } label: {
                    HStack {
                        if isPreparingWebInterface {
                            ProgressView()
                                .scaleEffect(0.85)
                        }
                        Label("Peblar web interface", systemImage: "globe")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(isPreparingWebInterface)
                .padding(.top, 4)
            }
            .padding()
        }
        .refreshable {
            await refresh()
        }
        .sheet(isPresented: $showWebInterface) {
            PeblarWebSheet(host: appEnv.currentHost)
        }
        .alert("Cannot open web interface", isPresented: Binding(
            get: { webAuthAlertMessage != nil },
            set: { if !$0 { webAuthAlertMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(webAuthAlertMessage ?? "")
        }
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 4) {
                    if let last = lastRefresh {
                        Text(last, format: .dateTime.hour().minute().second())
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if refreshState.isRefreshing {
                        ProgressView().scaleEffect(0.7)
                    } else {
                        Button {
                            Task { await refresh() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
            }
        }
        .task {
            await refresh()
        }
        .onReceive(Timer.publish(every: PeblarPollingInterval.seconds, tolerance: 0.5, on: .main, in: .common).autoconnect()) { _ in
            Task {
                guard !appEnv.isDashboardAutoRefreshPaused else { return }
                await refresh()
            }
        }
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
        .task(id: appEnv.currentHost + "-connector") {
            guard appEnv.isConnected, !appEnv.isDemoMode, !appEnv.currentHost.isEmpty else { return }
            let host = appEnv.currentHost
            for await event in PeblarConnectorWebSocket.events(host: host) {
                await MainActor.run { appEnv.applyConnectorEvent(event) }
            }
        }
    }

    /// Mirrors `NetworkView` / WebSocket: `true` when latest `/network/status` for Ethernet is `EConnected`.
    private var ethernetWebsocketConnected: Bool? {
        guard let live = networkStatusLive[PeblarNetworkStatusInterface.ethernet.rawValue] else { return nil }
        return live.status == "EConnected"
    }

    private func refresh() async {
        await refreshState.refresh {
            await appEnv.refreshDashboard()
            lastRefresh = Date()
        }
    }

}

// MARK: - EV Status Card

private struct EVStatusCard: View {

    @Environment(AppEnvironment.self) private var appEnv
    /// Last configured limit in whole amps when the API reported a positive `ChargeCurrentLimit` (mA).
    @State private var lastNonZeroLimitAmps: Int?
    @State private var isUpdatingChargeToggle = false
    @State private var isUpdatingSocketLock = false
    @State private var chargeToggleError: String?
    @State private var lockToggleError: String?
    private var sessionUptimeString: String? {
        guard let epoch = appEnv.activeSessionStartTime else { return nil }
        let s = max(0, Int(Date().timeIntervalSince1970) - epoch)
        let d = s / 86400
        let h = (s % 86400) / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        if d > 0 {
            return String(format: "%dd %02d:%02d:%02d", d, h, m, sec)
        }
        return String(format: "%02d:%02d:%02d", h, m, sec)
    }

    /// `true` when the configured charge current limit is greater than zero (mA).
    private var chargeLimitIsOn: Bool {
        guard let ev = appEnv.evInterface else { return false }
        return ev.chargeCurrentLimit > 0
    }

    private var chargeToggleBinding: Binding<Bool> {
        Binding(
            get: { chargeLimitIsOn },
            set: { newValue in
                Task { await setChargeEnabled(newValue) }
            }
        )
    }

    private var lockToggleVisible: Bool {
        guard appEnv.hardwareHasSocket == true else { return false }
        return appEnv.userConfig?.userKeepSocketLocked != nil || appEnv.evInterface?.lockState != nil
    }

    private var lockToggleBinding: Binding<Bool> {
        Binding(
            get: {
                if let pref = appEnv.userConfig?.userKeepSocketLocked {
                    return pref
                }
                return appEnv.evInterface?.lockState == true
            },
            set: { newValue in
                Task { await setUserKeepSocketLocked(newValue) }
            }
        )
    }

    var body: some View {
        CardContainer {
            HStack(alignment: .center, spacing: 12) {
                NavigationLink {
                    EVInterfaceView()
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("EV Status", systemImage: "ev.plug.ac.type.2.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        if let ev = appEnv.evInterface {
                            Text(ev.cpState.displayName)
                                .font(.title3.bold())
                                .foregroundStyle(statusColor(for: ev.cpState))

                            Text(
                                "Limit: \(PeblarMeterNumberFormat.ampsString1(Double(ev.chargeCurrentLimit) / 1000)) A  |  Actual: \(PeblarMeterNumberFormat.ampsString1(Double(ev.chargeCurrentLimitActual) / 1000)) A"
                            )
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Text("Source: \(ev.chargeCurrentLimitSource.rawValue)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)

                            if let lock = ev.lockStateDisplay {
                                Text("Cable lock: \(lock)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }

                            if let uptime = sessionUptimeString {
                                Text("Session duration: \(uptime)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }

                            if let authToken = appEnv.activeSessionAuthToken {
                                Text("AuthToken: \(authToken)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)

                                if let description = appEnv.activeSessionAuthDescription, !description.isEmpty {
                                    Text("RFID tag: \(description)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        } else {
                            Text("Loading…")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if appEnv.isDemoMode {
                    VStack(spacing: 4) {
                        NavigationLink {
                            SmartChargingView(dismissAfterSuccessfulSelection: true)
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: "bolt.circle")
                                    .font(.system(size: 48))
                                    .foregroundStyle(Color.blue)
                                Text("Charge")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityLabel("Charge")
                        .buttonStyle(.plain)
                        Toggle("Demo", isOn: Binding(
                            get: { true },
                            set: { if !$0 { appEnv.exitDemoMode() } }
                        ))
                        .labelsHidden()
                        if lockToggleVisible {
                            Text("Locked")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Toggle("Locked", isOn: lockToggleBinding)
                                .labelsHidden()
                        }
                    }
                    .fixedSize()
                } else {
                    VStack(spacing: 4) {
                        NavigationLink {
                            SmartChargingView(dismissAfterSuccessfulSelection: true)
                        } label: {
                            VStack(spacing: 4) {
                                if let ev = appEnv.evInterface {
                                    Image(systemName: ev.cpState == .charging ? "bolt.circle.fill" : "bolt.circle")
                                        .font(.system(size: 48))
                                        .foregroundStyle(statusColor(for: ev.cpState))
                                }
                                Text("Charge")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityLabel("Charge")
                        .buttonStyle(.plain)
                        Toggle("Charge", isOn: chargeToggleBinding)
                            .labelsHidden()
                            .disabled(isUpdatingChargeToggle || appEnv.apiClient == nil || appEnv.evInterface == nil)
                        if lockToggleVisible {
                            Text("Locked")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Toggle("Locked", isOn: lockToggleBinding)
                                .labelsHidden()
                                .disabled(isUpdatingSocketLock || appEnv.session == nil || appEnv.apiClient == nil)
                        }
                    }
                    .fixedSize()
                }
            }
        }
        .onChange(of: appEnv.evInterface?.chargeCurrentLimit) { _, new in
            if let new, new > 0 {
                lastNonZeroLimitAmps = new / 1000
            }
        }
        .alert("Could not update charging", isPresented: Binding(
            get: { chargeToggleError != nil },
            set: { if !$0 { chargeToggleError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(chargeToggleError ?? "")
        }
        .alert("Could not update socket lock", isPresented: Binding(
            get: { lockToggleError != nil },
            set: { if !$0 { lockToggleError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(lockToggleError ?? "")
        }
    }

    private func setChargeEnabled(_ enabled: Bool) async {
        if appEnv.isDemoMode { return }
        guard let api = appEnv.apiClient else { return }
        isUpdatingChargeToggle = true
        defer { isUpdatingChargeToggle = false }

        do {
            if enabled {
                let amps = lastNonZeroLimitAmps ?? appEnv.userConfig?.currentControlFixedChargeCurrentLimit ?? 16
                appEnv.evInterface = try await api.setEvInterface(chargeCurrentLimitAmps: amps)
            } else {
                if let ev = appEnv.evInterface, ev.chargeCurrentLimit > 0 {
                    lastNonZeroLimitAmps = ev.chargeCurrentLimit / 1000
                }
                appEnv.evInterface = try await api.setEvInterface(chargeCurrentLimitAmps: 0)
            }
        } catch {
            PeblarErrorPresentation.log(error, context: "EVStatusCard.setChargeEnabled")
            chargeToggleError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }

    private func setUserKeepSocketLocked(_ locked: Bool) async {
        if appEnv.isDemoMode {
            if let cfg = appEnv.userConfig {
                appEnv.userConfig = cfg.withUserKeepSocketLocked(locked)
            }
            if let ev = appEnv.evInterface, ev.lockState != nil {
                appEnv.evInterface = PeblarEVInterface(
                    chargeCurrentLimit: ev.chargeCurrentLimit,
                    chargeCurrentLimitActual: ev.chargeCurrentLimitActual,
                    chargeCurrentLimitSource: ev.chargeCurrentLimitSource,
                    cpState: ev.cpState,
                    forceSinglePhase: ev.forceSinglePhase,
                    lockState: locked
                )
            }
            return
        }
        guard let session = appEnv.session, let api = appEnv.apiClient else { return }
        isUpdatingSocketLock = true
        defer { isUpdatingSocketLock = false }
        lockToggleError = nil

        do {
            _ = try await session.patchUserConfiguration(PeblarUserKeepSocketLockedRequest(userKeepSocketLocked: locked))
            await appEnv.refreshUserConfig()
            appEnv.evInterface = try await api.evInterface()
        } catch {
            PeblarErrorPresentation.log(error, context: "EVStatusCard.setUserKeepSocketLocked")
            lockToggleError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }

    private func statusColor(for state: CPState) -> Color {
        switch state {
        case .charging: return .green
        case .chargingSuspended: return .yellow
        case .noEVConnected: return .secondary
        case .error, .fault, .invalid: return .red
        default: return .orange
        }
    }
}

// MARK: - Meter Summary Card

private struct MeterSummaryCard: View {

    @Environment(AppEnvironment.self) private var appEnv

    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                Label("Power & Energy", systemImage: "bolt.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                if let meter = appEnv.meter {
                    HStack(spacing: 0) {
                        MetricItem(
                            value: PeblarMeterNumberFormat.wattsString(meter.powerTotal),
                            unit: "W",
                            label: "Total Power"
                        )
                        Divider().frame(height: 44)
                        MetricItem(
                            value: PeblarMeterNumberFormat.kWhString2(meter.energySessionKWh),
                            unit: "kWh",
                            label: "Session"
                        )
                        Divider().frame(height: 44)
                        MetricItem(
                            value: PeblarMeterNumberFormat.ampsString2(meter.totalCurrentAmps),
                            unit: "A",
                            label: "Current"
                        )
                    }

                    Divider()

                    // Per-phase power
                    HStack {
                        PhaseLabel(phase: "L1", power: meter.powerPhase1, current: meter.currentPhase1)
                        Spacer()
                        PhaseLabel(phase: "L2", power: meter.powerPhase2, current: meter.currentPhase2)
                        Spacer()
                        PhaseLabel(phase: "L3", power: meter.powerPhase3, current: meter.currentPhase3)
                    }
                } else {
                    Text("Loading…")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct MetricItem: View {
    let value: String
    let unit: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value).font(.title2.monospacedDigit().bold())
                Text(unit).font(.caption).foregroundStyle(.secondary)
            }
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct PhaseLabel: View {
    let phase: String
    let power: Int
    let current: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(phase).font(.caption.bold()).foregroundStyle(.secondary)
            Text("\(PeblarMeterNumberFormat.wattsString(power)) W").font(.caption.monospacedDigit())
            Text("\(PeblarMeterNumberFormat.ampsString1(Double(current) / 1000)) A")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Alerts Card

private struct AlertsCard: View {
    let system: PeblarSystem
    let warningLabels: PeblarSystemStatusWarningLabels

    var body: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 8) {
                let errorCodes = system.displayedActiveErrorCodes
                if !errorCodes.isEmpty {
                    Label("Errors", systemImage: "exclamationmark.octagon.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.red)
                    ForEach(errorCodes, id: \.self) { code in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: String(code))
                                .font(.caption)
                                .foregroundStyle(.red)
                            Text(warningLabels.label(for: code) ?? "Unknown error")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                if !system.activeWarningCodes.isEmpty {
                    Label("Warnings", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                    ForEach(system.activeWarningCodes, id: \.self) { code in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: String(code))
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Text(warningLabels.label(for: code) ?? "Unknown warning")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - System Summary Card

private struct SystemSummaryCard: View {
    let system: PeblarSystem
    /// From WebSocket `/network/status`; `nil` until an Ethernet payload arrives.
    var ethernetWebsocketConnected: Bool?

    private var uptimeString: String {
        let s = system.uptime
        let d = s / 86400
        let h = (s % 86400) / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        if d > 0 {
            return String(format: "%dd %02d:%02d:%02d", d, h, m, sec)
        }
        return String(format: "%02d:%02d:%02d", h, m, sec)
    }

    var body: some View {
        CardContainer {
            HStack {
                NavigationLink { SystemStatusView() } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("System", systemImage: "server.rack")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text("Uptime: \(uptimeString)")
                            .font(.caption)
                        Text("FW \(system.firmwareVersion)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if system.wlanSignalStrength != nil || system.cellularSignalStrength != nil || ethernetWebsocketConnected == true {
                    NavigationLink { NetworkView() } label: {
                        VStack(alignment: .trailing, spacing: 4) {
                            if let wlan = system.wlanSignalStrength {
                                Label("\(wlan) dBm", systemImage: "wifi")
                                    .font(.caption)
                            }
                            if let cell = system.cellularSignalStrength {
                                Label("\(cell) dBm", systemImage: "antenna.radiowaves.left.and.right")
                                    .font(.caption)
                            }
                            if ethernetWebsocketConnected == true {
                                Label("Connected", systemImage: "cable.connector")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("dashboard.networkStatus")
                    .accessibilityHint("Opens network information")
                }
            }
        }
    }
}

// MARK: - Shared Card Container

struct CardContainer<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding()
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }
}
