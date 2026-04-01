import SwiftUI

struct ModbusView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var config: PeblarUserConfiguration?
    @State private var isLoading = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var loadError: String?

    var body: some View {
        List {
            if let err = loadError {
                LoadErrorCallout(message: err) {
                    Task { await load() }
                }
            }
            if let config {
                Section("Status") {
                    LabeledContent("Modbus API allowed", value: config.modbusServerAllowed ? "Yes" : "No")
                    LabeledContent("Modbus API enabled", value: config.modbusServerEnabled ? "Yes" : "No")
                    LabeledContent("Access mode", value: config.modbusServerAccessMode == .readWrite ? "Read/Write" : "Read-only")
                }

                if config.modbusServerAllowed {
                    Section("Control") {
                        Button {
                            Task { await setEnabled(true) }
                        } label: {
                            Label("Enable Modbus API", systemImage: "checkmark.circle.fill")
                        }
                        .disabled(config.modbusServerEnabled || isSaving)

                        Button(role: .destructive) {
                            Task { await setEnabled(false) }
                        } label: {
                            Label("Disable Modbus API", systemImage: "xmark.circle.fill")
                        }
                        .disabled(!config.modbusServerEnabled || isSaving)

                        Button {
                            Task { await setAccessMode(.readOnly) }
                        } label: {
                            Label("Set Read-only", systemImage: "lock.fill")
                        }
                        .disabled(config.modbusServerAccessMode == .readOnly || isSaving)

                        Button {
                            Task { await setAccessMode(.readWrite) }
                        } label: {
                            Label("Set Read/Write", systemImage: "lock.open.fill")
                        }
                        .disabled(config.modbusServerAccessMode == .readWrite || isSaving)
                    }
                } else {
                    Section {
                        Label("Modbus API is not available on this device", systemImage: "info.circle")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                }
            } else if isLoading {
                ProgressView("Loading…")
                    .frame(maxWidth: .infinity, alignment: .center)
                    .listRowBackground(Color.clear)
            }

            if isSaving {
                Section { ProgressView("Saving…").frame(maxWidth: .infinity, alignment: .center) }
            }
            if let error = errorMessage {
                Section { Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red).font(.caption) }
            }
            if let success = successMessage {
                Section { Label(success, systemImage: "checkmark.circle.fill").foregroundStyle(.green).font(.caption) }
            }
        }
        .navigationTitle("Modbus API")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await load() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        guard let session = appEnv.session else { return }
        isLoading = true
        loadError = nil
        do {
            config = try await session.userConfiguration()
        } catch {
            PeblarErrorPresentation.log(error, context: "ModbusView.load")
            loadError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
        isLoading = false
    }

    private func setEnabled(_ enabled: Bool) async {
        guard let session = appEnv.session else { return }
        isSaving = true
        errorMessage = nil
        successMessage = nil
        do {
            let req = PeblarModbusAccessRequest(modbusServerEnabled: enabled, modbusServerAccessMode: nil)
            _ = try await session.patchUserConfiguration(req)
            await load()
            successMessage = "Modbus API \(enabled ? "enabled" : "disabled")."
        } catch {
            PeblarErrorPresentation.log(error, context: "ModbusView.setEnabled")
            errorMessage = PeblarErrorPresentation.userFacingMessage(for: error)
        }
        isSaving = false
    }

    private func setAccessMode(_ mode: AccessMode) async {
        guard let session = appEnv.session else { return }
        isSaving = true
        errorMessage = nil
        successMessage = nil
        do {
            let req = PeblarModbusAccessRequest(modbusServerEnabled: nil, modbusServerAccessMode: mode)
            _ = try await session.patchUserConfiguration(req)
            await load()
            successMessage = "Access mode set to \(mode == .readWrite ? "Read/Write" : "Read-only")."
        } catch {
            PeblarErrorPresentation.log(error, context: "ModbusView.setAccessMode")
            errorMessage = PeblarErrorPresentation.userFacingMessage(for: error)
        }
        isSaving = false
    }
}
