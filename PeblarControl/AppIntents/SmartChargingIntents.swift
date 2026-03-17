import AppIntents
import Foundation

// MARK: - SmartChargingMode as AppEnum

extension SmartChargingMode: AppEnum {
    public static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "Charging Mode"
    }

    public static var caseDisplayRepresentations: [SmartChargingMode: DisplayRepresentation] {
        [
            .defaultMode: DisplayRepresentation(
                title: "Default",
                subtitle: "No smart charging strategy"
            ),
            .fastSolar: DisplayRepresentation(
                title: "Fast Solar",
                subtitle: "Grid and solar combined for fastest charging"
            ),
            .smartSolar: DisplayRepresentation(
                title: "Smart Solar",
                subtitle: "Optimised mix of grid and solar power"
            ),
            .pureSolar: DisplayRepresentation(
                title: "Pure Solar",
                subtitle: "Solar energy only"
            ),
            .scheduled: DisplayRepresentation(
                title: "Scheduled",
                subtitle: "Charge at scheduled times"
            ),
        ]
    }
}

// MARK: - Intent

struct SetSmartChargingModeIntent: AppIntent {

    static var title: LocalizedStringResource = "Set Peblar Charging Mode"
    static var description = IntentDescription(
        "Sets the smart charging mode on your Peblar EV charger.",
        categoryName: "Charging"
    )

    @Parameter(title: "Mode", description: "The smart charging mode to activate.")
    var mode: SmartChargingMode

    static var parameterSummary: some ParameterSummary {
        Summary("Set charging mode to \(\.$mode)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let creds = KeychainService.loadCredentials() else {
            throw PeblarIntentError.noCredentials
        }
        let session = PeblarSession(host: creds.host)
        try await session.login(password: creds.password)
        try await session.patchUserConfigurationVoid(PeblarSmartChargingRequest(mode: mode))
        return .result(dialog: "Charging mode set to \(mode.displayName).")
    }
}

// MARK: - Shortcuts Provider

struct PeblarShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: SetSmartChargingModeIntent(),
            phrases: [
                "Set \(.applicationName) charging mode",
                "Set \(.applicationName) to \(\.$mode)",
                "Change \(.applicationName) charging to \(\.$mode)",
            ],
            shortTitle: "Set Charging Mode",
            systemImageName: "sun.and.horizon.fill"
        )
    }
}

// MARK: - Errors

enum PeblarIntentError: Error, CustomLocalizedStringResourceConvertible {
    case noCredentials

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .noCredentials:
            return "No charger credentials found. Open Peblar Control and connect to your charger first."
        }
    }
}
