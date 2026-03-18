import Foundation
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

    private static let meterHistoryTimestampFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    // MARK: - Connection

    func connectWithSavedCredentials() async {
        guard let creds = KeychainService.loadCredentials() else { return }
        await connect(host: creds.host, password: creds.password)
    }

    func connect(host: String, password: String) async {
        isConnecting = true
        connectionError = nil

        let trimmedHost = host.trimmingCharacters(in: .whitespaces)
        let newSession = PeblarSession(host: trimmedHost)

        do {
            try await newSession.login(password: password)
            let token = try await newSession.apiToken()
            let newApiClient = PeblarAPIClient(host: trimmedHost, token: token)

            self.session = newSession
            self.apiClient = newApiClient
            self.currentHost = trimmedHost

            KeychainService.saveCredentials(ChargerCredentials(host: trimmedHost, password: password))
            isConnected = true
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            connectionError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }

        isConnecting = false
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

        activeSessionAuthToken = nil
        activeSessionAuthDescription = nil

        guard evInterface?.cpState == .charging, let session else { return }

        let now = Date()
        let startOfDay = Calendar.current.startOfDay(for: now)
        let start = Self.meterHistoryTimestampFormatter.string(from: startOfDay)
        let stop = Self.meterHistoryTimestampFormatter.string(from: now)

        async let meterHistory = try? session.meterHistory(start: start, stop: stop)
        async let rfidTokens = try? session.rfidTokens()

        guard let sessions = await meterHistory?.sessions else { return }
        guard let activeSession = sessions.last(where: {
            ($0.sessionStartTime?.isEmpty == false) &&
            ($0.sessionEndTime == nil || $0.sessionEndTime?.isEmpty == true)
        }) else { return }
        guard let authToken = activeSession.authToken?.trimmingCharacters(in: .whitespacesAndNewlines),
              !authToken.isEmpty else { return }

        activeSessionAuthToken = authToken
        if let token = await rfidTokens?.first(where: { $0.rfidTokenUid.caseInsensitiveCompare(authToken) == .orderedSame }) {
            activeSessionAuthDescription = token.rfidTokenDescription
        }
    }

    func refreshUserConfig() async {
        guard let session else { return }
        userConfig = try? await session.userConfiguration()
    }
}
