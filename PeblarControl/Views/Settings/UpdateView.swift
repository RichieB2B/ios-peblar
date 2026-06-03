import SwiftUI

struct UpdateView: View {

    let current: PeblarVersions
    let available: PeblarVersions

    @Environment(AppEnvironment.self) private var appEnv
    @State private var isUpdating = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var showFirmwareConfirm = false
    @State private var showCustomizationConfirm = false

    private var firmwareUpdateAvailable: Bool {
        current.firmware != available.firmware
    }

    private var customizationUpdateAvailable: Bool {
        current.customization != available.customization
    }

    var body: some View {
        List {
            Section("Firmware") {
                LabeledContent("Installed", value: current.firmware ?? "–")
                LabeledContent("Available", value: available.firmware ?? "–")
                if firmwareUpdateAvailable {
                    Button {
                        showFirmwareConfirm = true
                    } label: {
                        Label("Update Firmware", systemImage: "arrow.down.circle.fill")
                    }
                    .disabled(isUpdating)
                } else {
                    Label("Up to date", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                }
            }

            Section("Customization") {
                LabeledContent("Installed", value: current.customization ?? "–")
                LabeledContent("Available", value: available.customization ?? "–")
                if customizationUpdateAvailable {
                    Button {
                        showCustomizationConfirm = true
                    } label: {
                        Label("Update Customization", systemImage: "arrow.down.circle.fill")
                    }
                    .disabled(isUpdating)
                } else {
                    Label("Up to date", systemImage: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                }
            }

            if isUpdating {
                Section {
                    HStack {
                        ProgressView()
                        Text("Update in progress…")
                            .padding(.leading, 8)
                    }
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
        .navigationTitle("Apply Update")
        .alert("Update Firmware?", isPresented: $showFirmwareConfirm) {
            Button("Update", role: .destructive) { Task { await performUpdate(packageType: "Firmware") } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The charger will be updated to firmware version \(available.firmware ?? "latest"). The charger will reboot after the update.")
        }
        .alert("Update Customization?", isPresented: $showCustomizationConfirm) {
            Button("Update", role: .destructive) { Task { await performUpdate(packageType: "Customization") } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The charger will be updated to customization version \(available.customization ?? "latest").")
        }
    }

    private func performUpdate(packageType: String) async {
        guard let session = appEnv.session else { return }
        isUpdating = true
        errorMessage = nil
        successMessage = nil

        let host = appEnv.currentHost
        let statusGate = FirmwareUpdateStatusGate()

        // Open the websocket stream before triggering the HTTP request so we
        // don't miss status events that arrive immediately after the update POST.
        // Ignore terminal statuses until the update POST succeeds so a replayed
        // status from a previous run is not shown on the next attempt.
        let wsStream = PeblarFirmwareUpdateStatusWebSocket.events(host: host)
        let statusMonitor = Task<FirmwareUpdateStatus?, Never> {
            for await event in wsStream {
                if let status = await statusGate.terminalStatusIfAccepting(from: event) {
                    return status
                }
            }
            return nil
        }
        defer { statusMonitor.cancel() }

        do {
            try await session.update(packageType: packageType)
        } catch {
            errorMessage = PeblarErrorPresentation.userFacingMessage(for: error)
            isUpdating = false
            return
        }

        await statusGate.beginAcceptingTerminalStatuses()

        // Wait for a terminal fwupdate status event (max 5 minutes).
        let terminalStatus: FirmwareUpdateStatus? = await withTaskGroup(of: FirmwareUpdateStatus?.self) { group in
            group.addTask { await statusMonitor.value }
            group.addTask {
                try? await Task.sleep(nanoseconds: 5 * 60 * 1_000_000_000)
                return nil
            }
            let result = await group.next() ?? nil
            group.cancelAll()
            return result
        }

        switch terminalStatus {
        case .success:
            successMessage = String(localized: "The charger is rebooting, this can take several minutes. If connected with the Wi-Fi hotspot, you might need to manually connect to the charger on your device again.")
        case .downloadFailed:
            errorMessage = String(localized: "Failed to download firmware update package. Please try again at a later time.")
        case .notIdle:
            errorMessage = String(localized: "The system is not in the correct state to perform a firmware update. If the system is currently charging a vehicle, please stop charging before performing the firmware update.")
        case .swUpdate:
            errorMessage = String(localized: "The uploaded firmware was not accepted by the charger.")
        case .internalError:
            errorMessage = String(localized: "An internal error occurred during the firmware update.")
        case nil:
            errorMessage = String(localized: "The update status could not be determined. Check the charger's status manually.")
        }

        isUpdating = false
    }
}

/// Ignores replayed terminal fwupdate statuses until the current update POST succeeds.
private actor FirmwareUpdateStatusGate {
    private var acceptingTerminalStatuses = false

    func beginAcceptingTerminalStatuses() {
        acceptingTerminalStatuses = true
    }

    func terminalStatusIfAccepting(from event: FirmwareUpdateStatusEvent) -> FirmwareUpdateStatus? {
        guard acceptingTerminalStatuses, event.type == "event" else { return nil }
        let status = FirmwareUpdateStatus(rawValue: event.data.status)
        return status.isTerminal ? status : nil
    }
}
