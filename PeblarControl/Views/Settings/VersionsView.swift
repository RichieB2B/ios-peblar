import SwiftUI

struct VersionsView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var current: PeblarVersions?
    @State private var available: PeblarVersions?
    @State private var isLoading = false
    @State private var loadError: String?
    @State private var showUpdateView = false

    var body: some View {
        List {
            if let err = loadError {
                LoadErrorCallout(message: err) {
                    Task { await load() }
                }
            }
            if let current, let available {
                Section("Firmware") {
                    versionRow(
                        label: "Installed",
                        value: current.firmware ?? "–"
                    )
                    versionRow(
                        label: "Available",
                        value: available.firmware ?? "–",
                        isUpgrade: current.firmware != available.firmware
                    )
                }

                Section("Customization") {
                    versionRow(
                        label: "Installed",
                        value: current.customization ?? "–"
                    )
                    versionRow(
                        label: "Available",
                        value: available.customization ?? "–",
                        isUpgrade: current.customization != available.customization
                    )
                }

                let hasUpdate = current.firmware != available.firmware || current.customization != available.customization
                if hasUpdate {
                    Section {
                        NavigationLink {
                            UpdateView(current: current, available: available)
                        } label: {
                            Label("Update available — tap to update", systemImage: "arrow.triangle.2.circlepath.circle.fill")
                                .foregroundStyle(.blue)
                        }
                    }
                } else {
                    Section {
                        Label("All packages are up to date", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.green)
                    }
                }
            } else if isLoading {
                ProgressView("Loading versions…")
                    .frame(maxWidth: .infinity, alignment: .center)
                    .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Versions & Updates")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Task { await load() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .refreshable {
            await load()
        }
        .task { await load() }
    }

    @ViewBuilder
    private func versionRow(label: String, value: String, isUpgrade: Bool = false) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(isUpgrade ? .blue : .secondary)
            if isUpgrade {
                Image(systemName: "arrow.up.circle.fill")
                    .foregroundStyle(.blue)
                    .font(.caption)
            }
        }
    }

    private func load() async {
        guard let session = appEnv.session else { return }
        isLoading = true
        loadError = nil
        do {
            current = try await session.currentVersions()
        } catch {
            PeblarErrorPresentation.log(error, context: "VersionsView.load.current")
            loadError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
        do {
            available = try await session.availableVersions()
        } catch {
            PeblarErrorPresentation.log(error, context: "VersionsView.load.available")
            if loadError == nil {
                loadError = PeblarErrorPresentation.userFacingMessage(for: error)
            }
        }
        isLoading = false
    }
}
