import SwiftUI

struct RESTAPIView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var config: PeblarUserConfiguration?
    @State private var token: String?
    @State private var isLoading = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    @State private var showTokenCopied = false
    @State private var showRegenerateConfirm = false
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
                    LabeledContent("REST API allowed", value: config.localRestApiAllowed ? "Yes" : "No")
                    LabeledContent("REST API enabled", value: config.localRestApiEnabled ? "Yes" : "No")
                    LabeledContent("Access mode", value: config.localRestApiAccessMode == .readWrite ? "Read/Write" : "Read-only")
                }

                if let token {
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("API Token")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text(token)
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Button {
                            UIPasteboard.general.string = token
                            showTokenCopied = true
                        } label: {
                            Label("Copy Token", systemImage: "doc.on.doc")
                        }
                        Button(role: .destructive) {
                            showRegenerateConfirm = true
                        } label: {
                            Label("Regenerate Token", systemImage: "arrow.triangle.2.circlepath")
                        }
                        .disabled(isSaving)
                    } header: { Text("API Token") }
                }

                if config.localRestApiAllowed {
                    Section("Control") {
                        Button {
                            Task { await setEnabled(true) }
                        } label: {
                            Label("Enable REST API", systemImage: "checkmark.circle.fill")
                        }
                        .disabled(!config.localRestApiAllowed || config.localRestApiEnabled || isSaving)

                        Button(role: .destructive) {
                            Task { await setEnabled(false) }
                        } label: {
                            Label("Disable REST API", systemImage: "xmark.circle.fill")
                        }
                        .disabled(!config.localRestApiEnabled || isSaving)

                        Button {
                            Task { await setAccessMode(.readOnly) }
                        } label: {
                            Label("Set Read-only", systemImage: "lock.fill")
                        }
                        .disabled(config.localRestApiAccessMode == .readOnly || isSaving)

                        Button {
                            Task { await setAccessMode(.readWrite) }
                        } label: {
                            Label("Set Read/Write", systemImage: "lock.open.fill")
                        }
                        .disabled(config.localRestApiAccessMode == .readWrite || isSaving)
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
        .navigationTitle("Local REST API")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await load() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .overlay(alignment: .bottom) {
            if showTokenCopied {
                Text("Token copied to clipboard")
                    .font(.caption)
                    .padding(10)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onAppear {
                        Task {
                            try? await Task.sleep(for: .seconds(2))
                            withAnimation { showTokenCopied = false }
                        }
                    }
            }
        }
        .animation(.default, value: showTokenCopied)
        .alert("Regenerate API Token?", isPresented: $showRegenerateConfirm) {
            Button("Regenerate", role: .destructive) { Task { await regenerateToken() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The existing token will be invalidated. Any apps using the old token will need to be updated.")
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
            PeblarErrorPresentation.log(error, context: "RESTAPIView.load.config")
            loadError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
        do {
            token = try await session.apiToken()
        } catch {
            PeblarErrorPresentation.log(error, context: "RESTAPIView.load.token")
            if loadError == nil {
                loadError = PeblarErrorPresentation.userFacingMessage(for: error)
            }
        }
        isLoading = false
    }

    private func setEnabled(_ enabled: Bool) async {
        guard let session = appEnv.session else { return }
        isSaving = true
        errorMessage = nil
        successMessage = nil
        do {
            let req = PeblarRestApiAccessRequest(localRestApiEnabled: enabled, localRestApiAccessMode: nil)
            _ = try await session.patchUserConfiguration(req)
            await load()
            successMessage = "REST API \(enabled ? "enabled" : "disabled")."
        } catch {
            PeblarErrorPresentation.log(error, context: "RESTAPIView.setEnabled")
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
            let req = PeblarRestApiAccessRequest(localRestApiEnabled: nil, localRestApiAccessMode: mode)
            _ = try await session.patchUserConfiguration(req)
            await load()
            successMessage = "Access mode set to \(mode == .readWrite ? "Read/Write" : "Read-only")."
        } catch {
            PeblarErrorPresentation.log(error, context: "RESTAPIView.setAccessMode")
            errorMessage = PeblarErrorPresentation.userFacingMessage(for: error)
        }
        isSaving = false
    }

    private func regenerateToken() async {
        guard let session = appEnv.session else { return }
        isSaving = true
        errorMessage = nil
        successMessage = nil
        do {
            token = try await session.generateNewApiToken()
            successMessage = "New API token generated."
        } catch {
            PeblarErrorPresentation.log(error, context: "RESTAPIView.regenerateToken")
            errorMessage = PeblarErrorPresentation.userFacingMessage(for: error)
        }
        isSaving = false
    }
}
