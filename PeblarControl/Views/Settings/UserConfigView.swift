import PeblarModels
import SwiftUI

struct UserConfigView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var refreshState = RefreshState()
    @State private var chargeLimitAmps: Int = 16
    @State private var householdPowerLimitKw: Double = 0
    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var socketLockError: String?
    @State private var socketLockSuccess: String?
    @State private var householdPowerError: String?
    @State private var householdPowerSuccess: String?

    var body: some View {
        Group {
            if let config = appEnv.userConfig {
                List {
                    if let err = appEnv.userConfigRefreshError {
                        LoadErrorCallout(message: err) {
                            Task { await reload() }
                        }
                    }
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("User-defined charge limit")
                                Spacer()
                                Text("\(chargeLimitAmps) A")
                                    .bold().foregroundStyle(.blue).monospacedDigit()
                                    .accessibilityIdentifier("userConfig.chargeLimitValue")
                            }
                            Slider(
                                value: Binding(
                                    get: { Double(chargeLimitAmps) },
                                    set: { chargeLimitAmps = Int($0) }
                                ),
                                in: 6...32,
                                step: 1,
                                label: { Text("Limit") },
                                minimumValueLabel: { Text("6A").font(.caption2) },
                                maximumValueLabel: { Text("32A").font(.caption2) },
                                onEditingChanged: { isEditing in
                                    guard !isEditing else { return }
                                    Task { await saveChargeLimit() }
                                }
                            )
                                .disabled(refreshState.isBusy)
                                .accessibilityIdentifier("userConfig.chargeLimit")
                        }
                        .padding(.vertical, 4)

                        if let error = errorMessage {
                            Label(error, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red).font(.caption)
                        }
                        if let success = successMessage {
                            Label(success, systemImage: "checkmark.circle.fill")
                                .foregroundStyle(.green).font(.caption)
                        }

                    } header: {
                        Text("Charge Current Limit")
                    } footer: {
                        Text("Allowed: \(config.userDefinedChargeLimitCurrentAllowed ? "Yes" : "No")")
                    }

                    if Self.householdPowerControlsVisible(config) {
                        Section {
                            Toggle(
                                "Household power limit enabled",
                                isOn: Binding(
                                    get: { appEnv.userConfig?.userDefinedHouseholdPowerLimitEnabled ?? false },
                                    set: { newValue in Task { await saveHouseholdPowerLimitEnabled(newValue) } }
                                )
                            )
                            .disabled(refreshState.isBusy)

                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("Household import limit")
                                    Spacer()
                                    Text(String(format: "%.1f kW", householdPowerLimitKw))
                                        .bold()
                                        .foregroundStyle(.blue)
                                        .monospacedDigit()
                                }
                                Slider(
                                    value: $householdPowerLimitKw,
                                    in: 0...25,
                                    step: 0.1,
                                    label: {
                                        Text("Household limit")
                                    },
                                    minimumValueLabel: {
                                        Text("0 kW").font(.caption2)
                                    },
                                    maximumValueLabel: {
                                        Text("25 kW").font(.caption2)
                                    },
                                    onEditingChanged: { isEditing in
                                        guard !isEditing else { return }
                                        Task { await saveHouseholdPowerLimit() }
                                    }
                                )
                                .disabled(refreshState.isBusy)
                            }
                            .padding(.vertical, 4)

                            if let err = householdPowerError {
                                Label(err, systemImage: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.red)
                                    .font(.caption)
                            }
                            if let ok = householdPowerSuccess {
                                Label(ok, systemImage: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                    .font(.caption)
                            }

                        } header: {
                            Text("Household import")
                        } footer: {
                            Text("Source: \(config.userDefinedHouseholdPowerLimitSource ?? "—"). Limit is sent to the charger in watts (shown here as kW).")
                        }
                    }

                    if appEnv.hardwareHasSocket == true, config.userKeepSocketLocked != nil {
                        Section {
                            Toggle(
                                "Keep socket locked",
                                isOn: Binding(
                                    get: { appEnv.userConfig?.userKeepSocketLocked ?? false },
                                    set: { newValue in Task { await saveUserKeepSocketLocked(newValue) } }
                                )
                            )
                            .disabled(refreshState.isBusy)

                            if let err = socketLockError {
                                Label(err, systemImage: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.red)
                                    .font(.caption)
                            }
                            if let ok = socketLockSuccess {
                                Label(ok, systemImage: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                    .font(.caption)
                            }
                        } footer: {
                            Text("When enabled, the cable lock stays engaged after charging ends (hardware permitting).")
                        }
                    }

                    Section("BOP (Balance of Power)") {
                        LabeledContent("Source", value: config.bopSource)
                        LabeledContent("HomeWizard address", value: config.bopHomeWizardAddress.isEmpty ? "–" : config.bopHomeWizardAddress)
                        LabeledContent("Fixed charge current limit", value: "\(config.currentControlFixedChargeCurrentLimit) A")
                        LabeledContent(
                            "Fallback current",
                            value: String(format: "%g A", Double(config.bopFallbackCurrent) / 1000)
                        )
                        LabeledContent("BOP enabled", value: config.currentControlBopEnabled ? "Yes" : "No")
                        LabeledContent("CT type", value: config.currentControlBopEnabled ? "Enabled" : "–")
                        LabeledContent("Fuse rating", value: "\(config.currentControlBopFuseRating) A")
                    }

                    Section("Group Load Balancing") {
                        LabeledContent("Enabled", value: config.groupLoadBalancingEnabled ? "Yes" : "No")
                        LabeledContent("Role", value: config.groupLoadBalancingRole)
                        LabeledContent("Interface", value: config.groupLoadBalancingInterface)
                        LabeledContent("Group ID", value: "\(config.groupLoadBalancingGroupId)")
                        LabeledContent("Max current", value: "\(config.groupLoadBalancingMaxCurrent) A")
                        LabeledContent("Fallback current", value: "\(config.groupLoadBalancingFallbackCurrent) A")
                    }

                    Section("Solar Charging") {
                        LabeledContent("Allowed", value: config.solarChargingAllowed ? "Yes" : "No")
                        LabeledContent("Enabled", value: config.solarChargingEnabled ? "Yes" : "No")
                        LabeledContent("Mode", value: config.solarChargingMode.rawValue)
                        LabeledContent("Source", value: config.solarChargingSource)
                    }

                    Section("Scheduled Charging") {
                        LabeledContent("Allowed", value: config.scheduledChargingAllowed ? "Yes" : "No")
                        LabeledContent("Enabled", value: config.scheduledChargingEnabled ? "Yes" : "No")
                    }

                    Section("Phase Control") {
                        LabeledContent("Connected phases", value: "\(config.connectedPhases)")
                        LabeledContent("Phase rotation", value: config.phaseRotation)
                        LabeledContent("Ground monitoring", value: config.groundMonitoring ? "Yes" : "No")
                        LabeledContent("VDE phase imbalance", value: config.vdePhaseImbalanceEnabled ? "Enabled" : "Disabled")
                        LabeledContent("VDE limit", value: "\(config.vdePhaseImbalanceLimit) A")
                    }

                    Section("HMI") {
                        LabeledContent("Buzzer volume", value: "\(config.buzzerVolume)")
                        LabeledContent("LED mode", value: config.ledIntensityMode.rawValue)
                        LabeledContent("LED manual intensity", value: "\(config.ledIntensityManual)")
                        LabeledContent("LED min", value: "\(config.ledIntensityMin)")
                        LabeledContent("LED max", value: "\(config.ledIntensityMax)")
                    }

                    Section("Security & Access") {
                        if appEnv.hardwareHasSocket == true, config.userKeepSocketLocked == nil {
                            LabeledContent("Keep socket locked", value: "—")
                        }
                        LabeledContent("Charge without auth", value: config.sessionManagerChargeWithoutAuth ? "Yes" : "No")
                        LabeledContent("Smart charging allowed", value: config.localSmartChargingAllowed ? "Yes" : "No")
                    }

                    Section("Power Limit Input") {
                        LabeledContent("Enabled", value: config.powerLimitInputEnabled ? "Yes" : "No")
                        LabeledContent("DI1 inverse", value: config.powerLimitInputDi1Inverse ? "Yes" : "No")
                        LabeledContent("DI1 limit", value: "\(config.powerLimitInputDi1Limit) A")
                        LabeledContent("DI2 inverse", value: config.powerLimitInputDi2Inverse ? "Yes" : "No")
                        LabeledContent("DI2 limit", value: "\(config.powerLimitInputDi2Limit) A")
                    }

                    Section("Household Power Limit") {
                        LabeledContent("Allowed", value: config.userDefinedHouseholdPowerLimitAllowed ? "Yes" : "No")
                        LabeledContent("Enabled", value: config.userDefinedHouseholdPowerLimitEnabled ? "Yes" : "No")
                        LabeledContent("Source", value: config.userDefinedHouseholdPowerLimitSource ?? "—")
                        LabeledContent("Limit", value: String(format: "%.3f kW", Double(config.userDefinedHouseholdPowerLimit) / 1000))
                    }

                    Section("OCPP") {
                        LabeledContent("SECC OCPP active", value: config.seccOcppActive ? "Yes" : "No")
                        LabeledContent("SECC OCPP URI", value: config.seccOcppUri.isEmpty ? "–" : config.seccOcppUri)
                        LabeledContent("CPO name", value: config.predefinedCpoName.isEmpty ? "–" : config.predefinedCpoName)
                    }

                    Section("Smart Charging Mode") {
                        LabeledContent("Active mode", value: config.smartChargingMode.displayName)
                    }

                    Section("Time") {
                        LabeledContent("Time zone", value: config.timeZone)
                    }
                }
            } else if let err = appEnv.userConfigRefreshError {
                List {
                    LoadErrorCallout(message: err) {
                        Task { await reload() }
                    }
                }
            } else {
                ScrollView {
                    ProgressView("Loading configuration…")
                        .containerRelativeFrame([.horizontal, .vertical])
                }
            }
        }
        .navigationTitle("User Configuration")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await reload() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task {
            await reload()
        }
        .refreshable {
            await reload()
        }
        .onChange(of: appEnv.userConfig?.userDefinedHouseholdPowerLimit) { _, _ in
            syncHouseholdPowerLimitKwFromConfig()
        }
    }

    /// Loads user config from the charger and re-syncs the bound controls. Shared by `.task` and `.refreshable`.
    private func reload() async {
        await refreshState.refresh {
            await appEnv.refreshUserConfig()
            if let limit = appEnv.userConfig?.userDefinedChargeLimitCurrent, limit > 0 {
                chargeLimitAmps = min(32, max(6, limit))
            }
            syncHouseholdPowerLimitKwFromConfig()
        }
    }

    /// Charge-limit feature allowed and a real household meter source is selected (not absent, `none`, or `notselected`).
    private static func householdPowerControlsVisible(_ config: PeblarUserConfiguration) -> Bool {
        guard config.userDefinedChargeLimitCurrentAllowed else { return false }
        guard let raw = config.userDefinedHouseholdPowerLimitSource?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else { return false }
        if raw.caseInsensitiveCompare("notselected") == .orderedSame { return false }
        if raw.caseInsensitiveCompare("none") == .orderedSame { return false }
        return true
    }

    private func syncHouseholdPowerLimitKwFromConfig() {
        guard let w = appEnv.userConfig?.userDefinedHouseholdPowerLimit else { return }
        householdPowerLimitKw = min(25, max(0, Double(w) / 1000))
    }

    private func saveChargeLimit() async {
        guard refreshState.beginMutation() else { return }
        defer { refreshState.endMutation() }

        guard let session = appEnv.session else { return }
        errorMessage = nil
        successMessage = nil
        do {
            _ = try await session.patchUserConfiguration(PeblarSetChargeLimitRequest(userDefinedChargeLimitCurrent: chargeLimitAmps))
            await appEnv.refreshUserConfig()
            successMessage = "Charge limit set to \(chargeLimitAmps) A."
        } catch {
            PeblarErrorPresentation.log(error, context: "UserConfigView.saveChargeLimit")
            errorMessage = PeblarErrorPresentation.userFacingMessage(for: error)
            if let limit = appEnv.userConfig?.userDefinedChargeLimitCurrent, limit > 0 {
                chargeLimitAmps = min(32, max(6, limit))
            }
        }
    }

    private func saveUserKeepSocketLocked(_ locked: Bool) async {
        guard refreshState.beginMutation() else { return }
        defer { refreshState.endMutation() }

        guard appEnv.userConfig?.userKeepSocketLocked != nil else { return }
        if appEnv.isDemoMode {
            if let cfg = appEnv.userConfig {
                appEnv.userConfig = cfg.withUserKeepSocketLocked(locked)
            }
            socketLockError = nil
            socketLockSuccess = locked ? "Socket will stay locked after charging." : "Socket will unlock after charging."
            return
        }
        guard let session = appEnv.session else { return }
        socketLockError = nil
        socketLockSuccess = nil
        do {
            _ = try await session.patchUserConfiguration(PeblarUserKeepSocketLockedRequest(userKeepSocketLocked: locked))
            await appEnv.refreshUserConfig()
            socketLockSuccess = locked ? "Keep socket locked is on." : "Keep socket locked is off."
        } catch {
            PeblarErrorPresentation.log(error, context: "UserConfigView.saveUserKeepSocketLocked")
            socketLockError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }

    private func saveHouseholdPowerLimit() async {
        guard refreshState.beginMutation() else { return }
        defer { refreshState.endMutation() }

        guard let cfg = appEnv.userConfig, Self.householdPowerControlsVisible(cfg) else { return }
        let watts = Int((householdPowerLimitKw * 1000.0).rounded())
        if appEnv.isDemoMode {
            appEnv.userConfig = cfg.replacingHouseholdPower(limit: watts, limitEnabled: nil)
            householdPowerError = nil
            householdPowerSuccess = String(format: "Household import limit set to %.1f kW.", householdPowerLimitKw)
            return
        }
        guard let session = appEnv.session else { return }
        householdPowerError = nil
        householdPowerSuccess = nil
        do {
            _ = try await session.patchUserConfiguration(PeblarHouseholdPowerLimitRequest(userDefinedHouseholdPowerLimit: watts))
            await appEnv.refreshUserConfig()
            syncHouseholdPowerLimitKwFromConfig()
            householdPowerSuccess = "Household import limit updated."
        } catch {
            PeblarErrorPresentation.log(error, context: "UserConfigView.saveHouseholdPowerLimit")
            householdPowerError = PeblarErrorPresentation.userFacingMessage(for: error)
            syncHouseholdPowerLimitKwFromConfig()
        }
    }

    private func saveHouseholdPowerLimitEnabled(_ enabled: Bool) async {
        guard refreshState.beginMutation() else { return }
        defer { refreshState.endMutation() }

        guard let cfg = appEnv.userConfig, Self.householdPowerControlsVisible(cfg) else { return }
        if appEnv.isDemoMode {
            appEnv.userConfig = cfg.replacingHouseholdPower(limit: nil, limitEnabled: enabled)
            householdPowerError = nil
            householdPowerSuccess = enabled ? "Household power limit is on." : "Household power limit is off."
            return
        }
        guard let session = appEnv.session else { return }
        householdPowerError = nil
        householdPowerSuccess = nil
        do {
            _ = try await session.patchUserConfiguration(
                PeblarHouseholdPowerLimitEnableRequest(userDefinedHouseholdPowerLimitEnabled: enabled)
            )
            await appEnv.refreshUserConfig()
            householdPowerSuccess = enabled ? "Household power limit enabled." : "Household power limit disabled."
        } catch {
            PeblarErrorPresentation.log(error, context: "UserConfigView.saveHouseholdPowerLimitEnabled")
            householdPowerError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }
}
