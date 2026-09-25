import Foundation
import PeblarCore
import SwiftUI
import WidgetKit

@MainActor
@Observable
final class AppEnvironment {

    // MARK: - Connection State

    var isConnected = false
    var isConnecting = false
    var connectionError: String?
    var isDemoMode = false

    var session: PeblarSession?
    var apiClient: PeblarAPIClient?
    var currentHost: String = ""

    // MARK: - Dashboard refresh coordination

    /// Incremented while a screen that polls overlapping data (e.g. `MeterView`) is visible so the dashboard timer skips refresh.
    private(set) var dashboardAutoRefreshPauseCount = 0

    var isDashboardAutoRefreshPaused: Bool { dashboardAutoRefreshPauseCount > 0 }

    func beginDashboardAutoRefreshPause() {
        dashboardAutoRefreshPauseCount += 1
    }

    func endDashboardAutoRefreshPause() {
        dashboardAutoRefreshPauseCount = max(0, dashboardAutoRefreshPauseCount - 1)
    }

    /// Set when the last dashboard refresh had at least one failed API call (companion data may still be stale).
    var dashboardRefreshError: String?

    /// Set when loading user configuration from the charger fails.
    var userConfigRefreshError: String?

    // MARK: - Cached Data (refreshed on dashboard)

    var meter: PeblarMeter?
    var system: PeblarSystem?
    var systemStatusWarningLabels = PeblarSystemStatusWarningLabels.empty
    var evInterface: PeblarEVInterface?
    var health: PeblarHealth?
    var userConfig: PeblarUserConfiguration?
    /// From `GET .../system/info` (`HwHasSocket`). Used to hide socket-only UI (e.g. lock) on fixed-cable units.
    var hardwareHasSocket: Bool?
    var activeSessionAuthToken: String?
    var activeSessionAuthDescription: String?
    /// Unix epoch seconds at which the active charging session started.
    var activeSessionStartTime: Int?
    private var cachedChargingRfidTokens: [PeblarRfidToken]?
    private var lastActiveSessionDetailsRefresh: Date?
    private var lastChargingRfidTokensRefresh: Date?
    /// Last `PeblarMeter.energySession` (Wh) from a successful meter read; used to detect a new session when the value drops.
    private var lastMeterEnergySessionWh: Int?

    private static let activeSessionDetailsRefreshInterval: TimeInterval = 60 * 60

    private static let meterHistoryTimestampFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let keychainPasswordProvider: PeblarPasswordProvider = { host in
        guard let creds = KeychainService.loadCredentials(),
              creds.host.trimmingCharacters(in: .whitespaces) == host else {
            return nil
        }
        return creds.password
    }

    // MARK: - Connection

    func connectWithSavedCredentials() async {
        guard let creds = KeychainService.loadCredentials() else { return }
        await connect(host: creds.host, password: creds.password)
    }

    func connect(host: String, password: String) async {
        isConnecting = true
        connectionError = nil
        systemStatusWarningLabels = .empty

        let trimmedHost = host.trimmingCharacters(in: .whitespaces)
        let newSession = PeblarSession(host: trimmedHost, passwordProvider: Self.keychainPasswordProvider)

        do {
            try await newSession.login(password: password)
            let token = try await newSession.apiToken()
            let newApiClient = PeblarAPIClient(
                host: trimmedHost,
                token: token,
                passwordProvider: Self.keychainPasswordProvider
            )
            let warningLabels = await loadSystemStatusWarningLabels(from: newSession)

            self.session = newSession
            self.apiClient = newApiClient
            self.currentHost = trimmedHost
            self.systemStatusWarningLabels = warningLabels

            KeychainService.saveCredentials(ChargerCredentials(host: trimmedHost, password: password))
            isConnected = true
            WidgetCenter.shared.reloadAllTimelines()
            WidgetBackgroundRefresh.schedule()
        } catch {
            PeblarErrorPresentation.log(error, context: "connect")
            connectionError = PeblarErrorPresentation.userFacingMessage(for: error)
        }

        isConnecting = false
    }

    /// Re-authenticates with the charger so HTTP session cookies and the WLAC API token are current.
    /// The Peblar web interface loads in `WKWebView` using cookies from this login; call this before
    /// presenting that UI so the browser session is not stale after a long idle period.
    func ensureAuthenticationValidForWebInterface() async throws {
        guard isConnected, let session, !currentHost.isEmpty else {
            throw PeblarError.authenticationFailed
        }
        guard let creds = KeychainService.loadCredentials(),
              creds.host.trimmingCharacters(in: .whitespaces) == currentHost else {
            throw PeblarError.authenticationFailed
        }
        try await session.login(password: creds.password)
        let token = try await session.apiToken()
        apiClient = PeblarAPIClient(
            host: currentHost,
            token: token,
            passwordProvider: Self.keychainPasswordProvider
        )
    }

    func disconnect() {
        session = nil
        apiClient = nil
        currentHost = ""
        dashboardAutoRefreshPauseCount = 0
        dashboardRefreshError = nil
        userConfigRefreshError = nil
        isConnected = false
        isDemoMode = false
        meter = nil
        system = nil
        systemStatusWarningLabels = .empty
        evInterface = nil
        health = nil
        userConfig = nil
        hardwareHasSocket = nil
        activeSessionAuthToken = nil
        activeSessionAuthDescription = nil
        activeSessionStartTime = nil
        cachedChargingRfidTokens = nil
        lastActiveSessionDetailsRefresh = nil
        lastChargingRfidTokensRefresh = nil
        lastMeterEnergySessionWh = nil
        KeychainService.deleteCredentials()
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Demo Mode

    func enterDemoMode() {
        isDemoMode = true
        isConnected = true
        session = nil
        apiClient = nil
        currentHost = "demo.peblar.local"
        dashboardRefreshError = nil
        userConfigRefreshError = nil

        meter = PeblarMeter(
            currentPhase1: 15_800, currentPhase2: 15_600, currentPhase3: 15_700,
            energySession: 12_450, energyTotal: 845_320,
            powerPhase1: 3_630, powerPhase2: 3_588, powerPhase3: 3_611, powerTotal: 10_829,
            voltagePhase1: 230, voltagePhase2: 231, voltagePhase3: 230
        )

        system = PeblarSystem(
            activeErrorCodes: [], activeWarningCodes: [],
            cellularSignalStrength: nil, firmwareVersion: "1.10.0",
            forceSinglePhaseAllowed: true, phaseCount: 3,
            productPartNumber: "DEMO-PN-001",
            productSerialNumber: "PBLR-DEMO-123456",
            uptime: 86_400, wlanSignalStrength: -42
        )
        systemStatusWarningLabels = .empty

        evInterface = PeblarEVInterface(
            chargeCurrentLimit: 16_000, chargeCurrentLimitActual: 15_800,
            chargeCurrentLimitSource: .localRestApi,
            cpState: .charging, forceSinglePhase: false,
            lockState: true
        )

        health = PeblarHealth(accessMode: .readWrite, apiVersion: "1.0")

        userConfig = PeblarUserConfiguration(
            bopFallbackCurrent: 6000, bopHomeWizardAddress: "",
            bopSource: "None", connectedPhases: 3,
            currentControlBopEnabled: false, currentControlBopFuseRating: 25,
            currentControlFixedChargeCurrentLimit: 16,
            groundMonitoring: true,
            groupLoadBalancingEnabled: false, groupLoadBalancingFallbackCurrent: 6,
            groupLoadBalancingGroupId: 0, groupLoadBalancingInterface: "EEthernet",
            groupLoadBalancingMaxCurrent: 32, groupLoadBalancingRole: "Primary",
            buzzerVolume: 50,
            ledIntensityManual: 80, ledIntensityMax: 100, ledIntensityMin: 10,
            ledIntensityMode: .auto,
            localRestApiAccessMode: .readWrite, localRestApiAllowed: true,
            localRestApiEnabled: true, localSmartChargingAllowed: true,
            modbusServerAccessMode: .readWrite, modbusServerAllowed: true,
            modbusServerEnabled: false,
            phaseRotation: "RST",
            powerLimitInputDi1Inverse: false, powerLimitInputDi1Limit: 16,
            powerLimitInputDi2Inverse: false, powerLimitInputDi2Limit: 16,
            powerLimitInputEnabled: false,
            predefinedCpoName: "",
            scheduledChargingAllowed: true, scheduledChargingEnabled: false,
            seccOcppActive: false, seccOcppUri: "",
            sessionManagerChargeWithoutAuth: true,
            solarChargingAllowed: true, solarChargingEnabled: false,
            solarChargingMode: .optimizedSolar, solarChargingSource: "None",
            solarChargingCustomAlwaysCharge: false,
            solarChargingCustomPowerTarget: 0,
            solarChargingCustomPowerThreshold: -1300,
            timeZone: "Europe/Amsterdam",
            userDefinedChargeLimitCurrent: 16,
            userDefinedChargeLimitCurrentAllowed: true,
            userDefinedHouseholdPowerLimit: 11_000,
            userDefinedHouseholdPowerLimitAllowed: true,
            userDefinedHouseholdPowerLimitEnabled: false,
            userDefinedHouseholdPowerLimitSource: "P1 Meter",
            userKeepSocketLocked: true,
            vdePhaseImbalanceEnabled: false, vdePhaseImbalanceLimit: 20,
            webIfUpdateHelper: true
        )

        activeSessionAuthToken = "04A1B2C3D4E5F6"
        activeSessionAuthDescription = "Demo RFID Tag"
        activeSessionStartTime = Int(Date().addingTimeInterval(-3_600).timeIntervalSince1970)
        lastActiveSessionDetailsRefresh = nil
        lastChargingRfidTokensRefresh = nil
        lastMeterEnergySessionWh = meter?.energySession
        hardwareHasSocket = true
    }

    func exitDemoMode() {
        isDemoMode = false
        isConnected = false
        session = nil
        apiClient = nil
        currentHost = ""
        dashboardRefreshError = nil
        userConfigRefreshError = nil
        meter = nil
        system = nil
        systemStatusWarningLabels = .empty
        evInterface = nil
        health = nil
        userConfig = nil
        activeSessionAuthToken = nil
        activeSessionAuthDescription = nil
        activeSessionStartTime = nil
        cachedChargingRfidTokens = nil
        lastActiveSessionDetailsRefresh = nil
        lastChargingRfidTokensRefresh = nil
        lastMeterEnergySessionWh = nil
        hardwareHasSocket = nil
    }

    // MARK: - Data Refresh

    private func loadSystemStatusWarningLabels(from session: PeblarSession) async -> PeblarSystemStatusWarningLabels {
        do {
            return try await session.systemStatusWarningLabels()
        } catch {
            PeblarErrorPresentation.log(error, context: "loadSystemStatusWarningLabels")
            return .empty
        }
    }

    /// Populates `hardwareHasSocket` once per connection from system information.
    func ensureHardwareHasSocket() async {
        if isDemoMode { return }
        guard hardwareHasSocket == nil, let session else { return }
        do {
            hardwareHasSocket = try await session.systemInformation().hardwareHasSocket
        } catch {
            PeblarErrorPresentation.log(error, context: "ensureHardwareHasSocket")
        }
    }

    func refreshDashboard() async {
        if isDemoMode { return }
        guard let api = apiClient else { return }
        await ensureHardwareHasSocket()
        dashboardRefreshError = nil
        var firstFailureMessage: String?

        func record(_ name: String, _ error: Error) {
            PeblarErrorPresentation.log(error, context: "refreshDashboard.\(name)")
            if firstFailureMessage == nil {
                firstFailureMessage = PeblarErrorPresentation.userFacingMessage(for: error)
            }
        }

        let previousEnergySessionWh = lastMeterEnergySessionWh
        do {
            let newMeter = try await api.meter()
            meter = newMeter
            if let prev = previousEnergySessionWh, newMeter.energySession < prev {
                activeSessionAuthToken = nil
                activeSessionAuthDescription = nil
                activeSessionStartTime = nil
                cachedChargingRfidTokens = nil
                lastActiveSessionDetailsRefresh = nil
                lastChargingRfidTokensRefresh = nil
            }
            lastMeterEnergySessionWh = newMeter.energySession
        } catch {
            record("meter", error)
        }
        do { system = try await api.system() } catch { record("system", error) }
        do { evInterface = try await api.evInterface() } catch { record("evInterface", error) }
        do { health = try await api.health() } catch { record("health", error) }

        dashboardRefreshError = firstFailureMessage

        guard let session else { return }

        guard evInterface?.cpState != .noEVConnected else {
            activeSessionAuthToken = nil
            activeSessionAuthDescription = nil
            activeSessionStartTime = nil
            cachedChargingRfidTokens = nil
            lastActiveSessionDetailsRefresh = nil
            lastChargingRfidTokensRefresh = nil
            lastMeterEnergySessionWh = nil
            return
        }

        let now = Date()
        let shouldRefreshActiveSessionDetails = lastActiveSessionDetailsRefresh.map {
            now.timeIntervalSince($0) >= Self.activeSessionDetailsRefreshInterval
        } ?? (activeSessionAuthToken != nil)
        let shouldRefreshChargingRfidTokens = lastChargingRfidTokensRefresh.map {
            now.timeIntervalSince($0) >= Self.activeSessionDetailsRefreshInterval
        } ?? true

        if cachedChargingRfidTokens == nil || shouldRefreshChargingRfidTokens {
            do {
                cachedChargingRfidTokens = try await session.rfidTokens()
                lastChargingRfidTokensRefresh = now
            } catch {
                PeblarErrorPresentation.log(error, context: "refreshDashboard.rfidTokens")
            }
        }

        if let authToken = activeSessionAuthToken,
           activeSessionAuthDescription == nil,
           let token = cachedChargingRfidTokens?.first(where: {
               $0.rfidTokenUid.caseInsensitiveCompare(authToken) == .orderedSame
           }) {
            activeSessionAuthDescription = token.rfidTokenDescription
        }

        // Keep token/description cached while charging; refresh active-session details hourly.
        if activeSessionAuthToken != nil, !shouldRefreshActiveSessionDetails {
            return
        }

        let startDate = now.addingTimeInterval(-48 * 60 * 60)
        let start = Self.meterHistoryTimestampFormatter.string(from: startDate)
        let stop = Self.meterHistoryTimestampFormatter.string(from: now)

        let meterHistory: PeblarMeterHistory?
        do {
            meterHistory = try await session.meterHistory(start: start, stop: stop)
        } catch {
            PeblarErrorPresentation.log(error, context: "refreshDashboard.meterHistory")
            if activeSessionAuthToken != nil {
                lastActiveSessionDetailsRefresh = now
            }
            meterHistory = nil
        }

        guard let sessions = meterHistory?.sessions else { return }
        guard let activeSession = sessions.last(where: {
            ($0.sessionStartTime != nil) && ($0.sessionEndTime == nil)
        }) else {
            if activeSessionAuthToken != nil {
                lastActiveSessionDetailsRefresh = now
            }
            return
        }
        guard let authToken = activeSession.authToken?.trimmingCharacters(in: .whitespacesAndNewlines),
              !authToken.isEmpty else {
            if activeSessionAuthToken != nil {
                lastActiveSessionDetailsRefresh = now
            }
            return
        }

        activeSessionAuthToken = authToken
        activeSessionStartTime = activeSession.sessionStartTime
        if let token = cachedChargingRfidTokens?.first(where: { $0.rfidTokenUid.caseInsensitiveCompare(authToken) == .orderedSame }) {
            activeSessionAuthDescription = token.rfidTokenDescription
        } else {
            activeSessionAuthDescription = nil
        }
        lastActiveSessionDetailsRefresh = now
    }

    /// Merges real-time power/energy from the connector WebSocket event into `meter`,
    /// preserving current and voltage values from the last polled response.
    func applyConnectorEvent(_ event: ConnectorStatusEvent) {
        guard event.type == "event", let md = event.data.meterData else { return }
        let p1 = md.instantaneousPower.count > 0 ? md.instantaneousPower[0] : 0
        let p2 = md.instantaneousPower.count > 1 ? md.instantaneousPower[1] : 0
        let p3 = md.instantaneousPower.count > 2 ? md.instantaneousPower[2] : 0
        let existing = meter
        meter = PeblarMeter(
            currentPhase1: existing?.currentPhase1 ?? 0,
            currentPhase2: existing?.currentPhase2 ?? 0,
            currentPhase3: existing?.currentPhase3 ?? 0,
            energySession: md.sessionEnergy,
            energyTotal: md.totalEnergy,
            powerPhase1: p1,
            powerPhase2: p2,
            powerPhase3: p3,
            powerTotal: p1 + p2 + p3,
            voltagePhase1: existing?.voltagePhase1,
            voltagePhase2: existing?.voltagePhase2,
            voltagePhase3: existing?.voltagePhase3
        )
        ApplicationLogStore.append(
            category: "connector-ws",
            "power \(p1+p2+p3) W  session \(md.sessionEnergy) Wh  state \(event.data.state)"
        )
    }

    func refreshUserConfig() async {
        if isDemoMode { return }
        guard let session else { return }
        await ensureHardwareHasSocket()
        do {
            userConfig = try await session.userConfiguration()
            userConfigRefreshError = nil
        } catch {
            PeblarErrorPresentation.log(error, context: "refreshUserConfig")
            userConfigRefreshError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }
}
