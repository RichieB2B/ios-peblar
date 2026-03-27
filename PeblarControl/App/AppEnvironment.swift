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

    var session: PeblarSession?
    var apiClient: PeblarAPIClient?
    var currentHost: String = ""

    // MARK: - Cached Data (refreshed on dashboard)

    var meter: PeblarMeter?
    var system: PeblarSystem?
    var evInterface: PeblarEVInterface?
    var health: PeblarHealth?
    var userConfig: PeblarUserConfiguration?
    var activeSessionAuthToken: String?
    var activeSessionAuthDescription: String?
    /// Unix epoch seconds at which the active charging session started.
    var activeSessionStartTime: Int?
    private var cachedChargingRfidTokens: [PeblarRfidToken]?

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

            self.session = newSession
            self.apiClient = newApiClient
            self.currentHost = trimmedHost

            KeychainService.saveCredentials(ChargerCredentials(host: trimmedHost, password: password))
            isConnected = true
            WidgetCenter.shared.reloadAllTimelines()
            WidgetBackgroundRefresh.schedule()
        } catch {
            connectionError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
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
        isConnected = false
        meter = nil
        system = nil
        evInterface = nil
        health = nil
        userConfig = nil
        activeSessionAuthToken = nil
        activeSessionAuthDescription = nil
        activeSessionStartTime = nil
        cachedChargingRfidTokens = nil
        KeychainService.deleteCredentials()
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Data Refresh

    func refreshDashboard() async {
        guard let api = apiClient else { return }
        async let meterData = try? api.meter()
        async let systemData = try? api.system()
        async let evData = try? api.evInterface()
        async let healthData = try? api.health()

        meter = await meterData
        system = await systemData
        evInterface = await evData
        health = await healthData

        guard let session else { return }

        guard evInterface?.cpState != .noEVConnected else {
            activeSessionAuthToken = nil
            activeSessionAuthDescription = nil
            activeSessionStartTime = nil
            cachedChargingRfidTokens = nil
            return
        }

        if cachedChargingRfidTokens == nil {
            cachedChargingRfidTokens = try? await session.rfidTokens()
        }

        if let authToken = activeSessionAuthToken,
           activeSessionAuthDescription == nil,
           let token = cachedChargingRfidTokens?.first(where: {
               $0.rfidTokenUid.caseInsensitiveCompare(authToken) == .orderedSame
           }) {
            activeSessionAuthDescription = token.rfidTokenDescription
        }

        // Keep token/description cached while charging; only resolve once per charging period.
        if activeSessionAuthToken != nil {
            return
        }

        let now = Date()
        let startDate = now.addingTimeInterval(-48 * 60 * 60)
        let start = Self.meterHistoryTimestampFormatter.string(from: startDate)
        let stop = Self.meterHistoryTimestampFormatter.string(from: now)

        let meterHistory = try? await session.meterHistory(start: start, stop: stop)

        guard let sessions = meterHistory?.sessions else { return }
        guard let activeSession = sessions.last(where: {
            ($0.sessionStartTime != nil) && ($0.sessionEndTime == nil)
        }) else { return }
        guard let authToken = activeSession.authToken?.trimmingCharacters(in: .whitespacesAndNewlines),
              !authToken.isEmpty else { return }

        activeSessionAuthToken = authToken
        activeSessionStartTime = activeSession.sessionStartTime
        if let token = cachedChargingRfidTokens?.first(where: { $0.rfidTokenUid.caseInsensitiveCompare(authToken) == .orderedSame }) {
            activeSessionAuthDescription = token.rfidTokenDescription
        }
    }

    func refreshUserConfig() async {
        guard let session else { return }
        userConfig = try? await session.userConfiguration()
    }
}
