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
        do {
            try await session.update(packageType: packageType)
            successMessage = "\(packageType) update triggered successfully."
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
        isUpdating = false
    }
}
