import SwiftUI

private struct SmartChargingModeIcon: View {
    let mode: SmartChargingMode

    var body: some View {
        switch mode {
        case .fastSolar:
            ZStack {
                Image(systemName: "sun.max.fill")
                    .foregroundStyle(.tint)
                Image(systemName: "bolt.fill")
                    .font(.system(size: 7, weight: .bold))
                    .foregroundStyle(.white)
            }
        default:
            Image(systemName: mode.systemImage)
        }
    }
}

struct SmartChargingView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var refreshState = RefreshState()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    private let dismissAfterSuccessfulSelection: Bool
    @State private var selectedMode: SmartChargingMode?
    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var showingCustomEditor = false
    @State private var firmwareVersion: String?

    init(dismissAfterSuccessfulSelection: Bool = false) {
        self.dismissAfterSuccessfulSelection = dismissAfterSuccessfulSelection
    }

    var body: some View {
        List {
            Section {
                if let config = appEnv.userConfig {
                    Text("Current mode: **\(config.smartChargingMode.displayName)**")
                        .font(.subheadline)
                }
            } header: {
                Text("Current Mode")
            }

            Section {
                ForEach(SmartChargingMode.availableCases(firmware: firmwareVersion)) { mode in
                    HStack(spacing: 12) {
                        Button {
                            guard appEnv.userConfig?.smartChargingMode != mode else { return }
                            selectedMode = mode
                            Task { await applyMode(mode) }
                        } label: {
                            HStack {
                                Label {
                                    Text(mode.displayName)
                                        .foregroundStyle(.primary)
                                } icon: {
                                    SmartChargingModeIcon(mode: mode)
                                }
                                Spacer()
                                if selectedMode == mode {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.blue)
                                } else if selectedMode == nil && appEnv.userConfig?.smartChargingMode == mode {
                                    Image(systemName: "checkmark.circle")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(refreshState.isBusy)

                        if mode == .customSolar {
                            Button {
                                showingCustomEditor = true
                            } label: {
                                Image(systemName: "pencil")
                                    .foregroundStyle(.tint)
                                    .accessibilityLabel("Edit \(mode.displayName) options")
                            }
                            .disabled(refreshState.isBusy)
                        }
                    }
                }
            } header: {
                Text("Select Mode")
            }

            if let error = errorMessage {
                Section {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .font(.caption)
                }
            }

            if let success = successMessage {
                Section {
                    Label(success, systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.caption)
                }
            }

        }
        .navigationTitle("Smart Charging")
        .sheet(isPresented: $showingCustomEditor) {
            SolarChargingCustomEditorView()
        }
        .refreshable {
            await loadCurrentModeFromCharger()
        }
        .task(id: appEnv.isConnected) {
            await loadCurrentModeFromCharger()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await loadCurrentModeFromCharger() }
        }
    }

    /// Loads `userConfig` from the charger. Not tied to a one-shot `.task` so restored navigation
    /// and foregrounding the app still show the current mode.
    private func loadCurrentModeFromCharger() async {
        guard appEnv.isConnected, !showingCustomEditor else { return }
        await refreshState.refresh {
            await appEnv.refreshUserConfig()
            guard !appEnv.isDemoMode, let session = appEnv.session else { return }
            if let versions = try? await session.currentVersions() {
                firmwareVersion = versions.firmware
            }
        }
    }

    private func applyMode(_ mode: SmartChargingMode) async {
        guard refreshState.beginMutation() else {
            selectedMode = nil
            return
        }
        defer { refreshState.endMutation() }

        if appEnv.isDemoMode {
            errorMessage = nil
            successMessage = nil
            await showSuccessAndDismissIfNeeded(for: mode)
            return
        }

        guard let session = appEnv.session else {
            selectedMode = nil
            return
        }
        errorMessage = nil
        successMessage = nil

        do {
            let request = PeblarSmartChargingRequest(mode: mode)
            try await session.patchUserConfigurationVoid(request)
            await appEnv.refreshUserConfig()
            selectedMode = nil
            await showSuccessAndDismissIfNeeded(for: mode)
        } catch {
            selectedMode = nil
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func showSuccessAndDismissIfNeeded(for mode: SmartChargingMode) async {
        successMessage = "Smart charging mode updated to \(mode.displayName)."
        guard dismissAfterSuccessfulSelection else { return }
        try? await Task.sleep(for: .seconds(1))
        guard !Task.isCancelled else { return }
        dismiss()
    }
}

/// Editor for the Custom Solar charging options (`SolarChargingCustom*`).
private struct SolarChargingCustomEditorView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @Environment(\.dismiss) private var dismiss

    @State private var isLoading = true
    @State private var alwaysCharge = false
    @State private var powerTargetWatts = 0
    @State private var powerThresholdWatts = 0
    /// `false` when the charger reported none of the custom keys (older firmware).
    @State private var firmwareSupportsOptions = true
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var successMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading custom solar options…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    editor
                }
            }
            .navigationTitle("Custom Solar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .bold()
                        .disabled(isLoading || isSaving)
                }
            }
            .task { await load() }
        }
    }

    private var editor: some View {
        List {
            Section {
                Toggle("Always charge", isOn: $alwaysCharge)
            } header: {
                Text("Behaviour")
            } footer: {
                Text("When on, charging keeps going even if solar surplus drops below the threshold.")
            }

            Section {
                Stepper(value: $powerTargetWatts, in: -10_000...22_000, step: 100) {
                    LabeledContent("Power target") {
                        Text(Self.wattsLabel(powerTargetWatts)).monospacedDigit()
                    }
                }
                Stepper(value: $powerThresholdWatts, in: -10_000...22_000, step: 100) {
                    LabeledContent("Power threshold") {
                        Text(Self.wattsLabel(powerThresholdWatts)).monospacedDigit()
                    }
                }
            } header: {
                Text("Solar Power")
            } footer: {
                Text("Target charging power, and the minimum solar surplus needed to (re)start charging.")
            }

            if !firmwareSupportsOptions {
                Section {
                    Label(
                        "This charger didn't report custom solar options. Saving will send the values anyway.",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(.orange)
                    .font(.caption)
                }
            }

            if let error = errorMessage {
                Section {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .font(.caption)
                }
            }

            if let success = successMessage {
                Section {
                    Label(success, systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.caption)
                }
            }
        }
    }

    /// Reads the current configuration from the charger before the controls are shown.
    private func load() async {
        defer { isLoading = false }

        if appEnv.isDemoMode {
            apply(appEnv.userConfig)
            return
        }

        guard let session = appEnv.session else {
            errorMessage = "Not connected to a charger."
            return
        }

        do {
            let config = try await session.userConfiguration()
            appEnv.userConfig = config
            apply(config)
        } catch {
            PeblarErrorPresentation.log(error, context: "SolarChargingCustomEditorView.load")
            errorMessage = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }

    private func apply(_ config: PeblarUserConfiguration?) {
        guard let config else {
            errorMessage = "Configuration unavailable."
            return
        }
        alwaysCharge = config.solarChargingCustomAlwaysCharge ?? false
        powerTargetWatts = config.solarChargingCustomPowerTarget ?? 0
        powerThresholdWatts = config.solarChargingCustomPowerThreshold ?? 0
        firmwareSupportsOptions = config.solarChargingCustomAlwaysCharge != nil
            || config.solarChargingCustomPowerTarget != nil
            || config.solarChargingCustomPowerThreshold != nil
    }

    private static func wattsLabel(_ watts: Int) -> String {
        String(format: "%d W · %g kW", watts, Double(watts) / 1000)
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        successMessage = nil
        defer { isSaving = false }

        let request = PeblarSolarChargingCustomRequest(
            solarChargingCustomAlwaysCharge: alwaysCharge,
            solarChargingCustomPowerTarget: powerTargetWatts,
            solarChargingCustomPowerThreshold: powerThresholdWatts
        )

        if appEnv.isDemoMode {
            if let cfg = appEnv.userConfig {
                appEnv.userConfig = cfg.replacingSolarChargingCustom(
                    alwaysCharge: alwaysCharge,
                    powerTarget: powerTargetWatts,
                    powerThreshold: powerThresholdWatts
                )
            }
            successMessage = "Custom solar options updated."
            try? await Task.sleep(for: .milliseconds(600))
            dismiss()
            return
        }

        guard let session = appEnv.session else {
            errorMessage = "Not connected to a charger."
            return
        }

        do {
            try await session.patchUserConfigurationVoid(request)
            await appEnv.refreshUserConfig()
            successMessage = "Custom solar options updated."
            try? await Task.sleep(for: .milliseconds(600))
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
