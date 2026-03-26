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
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedMode: SmartChargingMode?
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var successMessage: String?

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
                ForEach(SmartChargingMode.allCases) { mode in
                    Button {
                        selectedMode = mode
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
                    }
                    .disabled(isSaving)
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

            Section {
                Button {
                    Task { await applyMode() }
                } label: {
                    HStack {
                        Spacer()
                        if isSaving {
                            ProgressView().padding(.trailing, 4)
                        }
                        Text(isSaving ? "Applying…" : "Apply")
                            .bold()
                        Spacer()
                    }
                }
                .disabled(selectedMode == nil || isSaving)
            }
        }
        .navigationTitle("Smart Charging")
        .task(id: appEnv.isConnected) {
            await loadCurrentModeFromCharger()
        }
        .onAppear {
            Task { await loadCurrentModeFromCharger() }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await loadCurrentModeFromCharger() }
        }
    }

    /// Loads `userConfig` from the charger. Not tied to a one-shot `.task` so restored navigation
    /// and foregrounding the app still show the current mode.
    private func loadCurrentModeFromCharger() async {
        guard appEnv.isConnected else { return }
        await appEnv.refreshUserConfig()
    }

    private func applyMode() async {
        guard let mode = selectedMode, let session = appEnv.session else { return }
        isSaving = true
        errorMessage = nil
        successMessage = nil

        do {
            let request = PeblarSmartChargingRequest(mode: mode)
            try await session.patchUserConfigurationVoid(request)
            await appEnv.refreshUserConfig()
            selectedMode = nil
            successMessage = "Smart charging mode updated to \(mode.displayName)."
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }

        isSaving = false
    }
}
