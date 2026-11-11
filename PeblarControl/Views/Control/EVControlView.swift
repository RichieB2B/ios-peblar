import SwiftUI

struct EVControlView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var refreshState = RefreshState()
    @State private var chargeLimitAmps: Int = 16
    @State private var forceSinglePhase: Bool = false
    @State private var isUnlockingChargePort = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var loadError: String?

    private let minAmps = 6
    private let maxAmps = 32

    var body: some View {
        List {
            if let err = loadError {
                LoadErrorCallout(message: err) {
                    Task { await refresh() }
                }
            }
            // Current EV Status
            if let ev = appEnv.evInterface {
                Section("Current EV Status") {
                    LabeledContent("CP State", value: ev.cpState.displayName)
                    LabeledContent("Current limit", value: "\(PeblarMeterNumberFormat.ampsString1(Double(ev.chargeCurrentLimit) / 1000)) A")
                    LabeledContent("Actual limit", value: "\(PeblarMeterNumberFormat.ampsString1(Double(ev.chargeCurrentLimitActual) / 1000)) A")
                    LabeledContent("Limited by", value: ev.chargeCurrentLimitSource.rawValue)
                    LabeledContent("Single phase", value: ev.forceSinglePhase ? "Forced" : "Auto")
                    if let lock = ev.lockStateDisplay {
                        LabeledContent("Cable lock", value: lock)
                    }
                    if ev.lockState != nil {
                        Button {
                            Task { await unlockSocket() }
                        } label: {
                            HStack {
                                if isUnlockingChargePort { ProgressView().padding(.trailing, 4) }
                                Text("Unlock charge cable")
                            }
                        }
                        .disabled(refreshState.isBusy || (!appEnv.isDemoMode && appEnv.apiClient == nil))
                    }
                }
            }

            // Charge Current Limit
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Charge current limit")
                        Spacer()
                        Text("\(PeblarMeterNumberFormat.ampsString1(Double(chargeLimitAmps))) A")
                            .bold()
                            .foregroundStyle(.blue)
                            .monospacedDigit()
                    }
                    Slider(
                        value: Binding(
                            get: { Double(chargeLimitAmps) },
                            set: { chargeLimitAmps = Int($0) }
                        ),
                        in: Double(minAmps)...Double(maxAmps),
                        step: 1,
                        label: {
                            Text("Charge limit")
                        },
                        minimumValueLabel: {
                            Text("\(PeblarMeterNumberFormat.integerString(minAmps))A").font(.caption2)
                        },
                        maximumValueLabel: {
                            Text("\(PeblarMeterNumberFormat.integerString(maxAmps))A").font(.caption2)
                        },
                        onEditingChanged: { isEditing in
                            guard !isEditing else { return }
                            Task { await apply() }
                        }
                    )
                    .disabled(refreshState.isBusy)
                }
                .padding(.vertical, 4)
            } header: {
                Text("Set Charge Current Limit")
            } footer: {
                Text("Sets the maximum charge current. The actual current may be lower due to hardware or environmental limits.")
            }

            // Force Single Phase
            Section {
                Toggle(
                    "Force single-phase charging",
                    isOn: Binding(
                        get: { forceSinglePhase },
                        set: { newValue in
                            forceSinglePhase = newValue
                            Task { await apply() }
                        }
                    )
                )
                .disabled(refreshState.isBusy)
            } footer: {
                Text("When enabled, the charger uses only one phase even if three phases are available.")
            }

            // Error / success messages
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
        .navigationTitle("EV Interface Control")
        .refreshable {
            await refresh()
        }
        .task { await refresh() }
    }

    private func refresh() async {
        await refreshState.refresh { await load() }
    }

    private func load() async {
        guard let api = appEnv.apiClient else { return }
        do {
            let ev = try await api.evInterface()
            appEnv.evInterface = ev
            chargeLimitAmps = max(minAmps, min(maxAmps, ev.chargeCurrentLimit / 1000))
            forceSinglePhase = ev.forceSinglePhase
            loadError = nil
        } catch {
            PeblarErrorPresentation.log(error, context: "EVControlView.load")
            loadError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }

    private func apply() async {
        guard refreshState.beginMutation() else { return }
        defer { refreshState.endMutation() }

        guard let api = appEnv.apiClient else { return }
        errorMessage = nil
        successMessage = nil

        do {
            appEnv.evInterface = try await api.setEvInterface(
                chargeCurrentLimitAmps: chargeLimitAmps,
                forceSinglePhase: forceSinglePhase
            )
            successMessage = "EV interface updated successfully."
        } catch {
            PeblarErrorPresentation.log(error, context: "EVControlView.apply")
            errorMessage = PeblarErrorPresentation.userFacingMessage(for: error)
            if let ev = appEnv.evInterface {
                chargeLimitAmps = max(minAmps, min(maxAmps, ev.chargeCurrentLimit / 1000))
                forceSinglePhase = ev.forceSinglePhase
            }
            await load()
        }
    }

    private func unlockSocket() async {
        guard refreshState.beginMutation() else { return }
        defer { refreshState.endMutation() }

        errorMessage = nil
        successMessage = nil

        if appEnv.isDemoMode {
            if let ev = appEnv.evInterface, ev.lockState != nil {
                appEnv.evInterface = PeblarEVInterface(
                    chargeCurrentLimit: ev.chargeCurrentLimit,
                    chargeCurrentLimitActual: ev.chargeCurrentLimitActual,
                    chargeCurrentLimitSource: ev.chargeCurrentLimitSource,
                    cpState: ev.cpState,
                    forceSinglePhase: ev.forceSinglePhase,
                    lockState: false
                )
            }
            successMessage = "Unlock charge cable requested."
            return
        }

        guard let session = appEnv.session, let api = appEnv.apiClient else { return }
        isUnlockingChargePort = true
        defer { isUnlockingChargePort = false }

        do {
            try await session.unlockSocket()
            appEnv.evInterface = try await api.evInterface()
            successMessage = "Unlock charge cable requested."
        } catch {
            PeblarErrorPresentation.log(error, context: "EVControlView.unlockSocket")
            errorMessage = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }
}
