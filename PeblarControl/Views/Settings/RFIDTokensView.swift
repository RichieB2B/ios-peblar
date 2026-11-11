import SwiftUI

struct RFIDTokensView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var tokens: [PeblarRfidToken] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showAddSheet = false
    @State private var tokenToDelete: PeblarRfidToken?
    @State private var showDeleteConfirm = false

    var body: some View {
        List {
            if appEnv.userConfig?.seccOcppActive == true {
                Section {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(.blue)
                            .font(.body)
                        Text("Access control is handled by OCPP. RFID tags added here are only used to enrich session information.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }

            if tokens.isEmpty && !isLoading {
                ContentUnavailableView(
                    "No RFID Tags",
                    systemImage: "person.badge.key",
                    description: Text("No tags in the standalone authentication list.")
                )
                .listRowBackground(Color.clear)
            } else {
                ForEach(tokens) { token in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(token.rfidTokenDescription.isEmpty ? "(no description)" : token.rfidTokenDescription)
                            .font(.headline)
                        Text(token.rfidTokenUid)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            tokenToDelete = token
                            showDeleteConfirm = true
                        } label: {
                            Label("Delete", systemImage: "trash.fill")
                        }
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
        }
        .navigationTitle("RFID Tags")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack {
                    if isLoading { ProgressView().scaleEffect(0.8) }
                    Button { Task { await load() } } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    Button { showAddSheet = true } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .alert("Delete RFID Tag?", isPresented: $showDeleteConfirm, presenting: tokenToDelete) { token in
            Button("Delete", role: .destructive) { Task { await delete(token: token) } }
            Button("Cancel", role: .cancel) {}
        } message: { token in
            Text("Remove tag \"\(token.rfidTokenDescription.isEmpty ? token.rfidTokenUid : token.rfidTokenDescription)\" from the standalone authentication list?")
        }
        .sheet(isPresented: $showAddSheet) {
            AddRFIDTokenView { uid, description in
                Task { await add(uid: uid, description: description) }
            }
        }
        .refreshable {
            await appEnv.refreshUserConfig()
            await load()
        }
        .task {
            await appEnv.refreshUserConfig()
            await load()
        }
    }

    private func load() async {
        guard let session = appEnv.session else { return }
        isLoading = true
        errorMessage = nil
        do {
            tokens = try await session.rfidTokens()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
        isLoading = false
    }

    private func add(uid: String, description: String) async {
        guard let session = appEnv.session else { return }
        errorMessage = nil
        do {
            try await session.addRfidToken(uid: uid, description: description)
            await load()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func delete(token: PeblarRfidToken) async {
        guard let session = appEnv.session else { return }
        errorMessage = nil
        do {
            try await session.deleteRfidToken(uid: token.rfidTokenUid)
            tokens.removeAll { $0.rfidTokenUid == token.rfidTokenUid }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

// MARK: - Add Token Sheet

struct AddRFIDTokenView: View {

    let onAdd: (String, String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var uid = ""
    @State private var description = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                            .font(.body)
                        Text("RFID tags are written to NVRAM that has a limited number of write cycles. Adding many RFID tags might wear out the NVRAM and stop your charger from working. Use with caution.")
                            .font(.subheadline)
                    }
                    .padding(.vertical, 2)
                }

                Section {
                    TextField("RFID Tag UID (e.g. 04:AB:CD:12:34)", text: $uid)
                        .autocapitalization(.allCharacters)
                        .autocorrectionDisabled()
                } header: {
                    Text("Tag UID")
                } footer: {
                    Text("The unique identifier printed on or transmitted by the RFID card/fob.")
                }

                Section {
                    TextField("Description (e.g. John's key fob)", text: $description)
                } header: {
                    Text("Description")
                }
            }
            .navigationTitle("Add RFID Tag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd(uid, description)
                        dismiss()
                    }
                    .disabled(uid.isEmpty)
                }
            }
        }
    }
}
