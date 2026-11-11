import SwiftUI

struct HealthView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var loadError: String?

    var body: some View {
        Group {
            if let health = appEnv.health {
                List {
                    if let err = loadError {
                        LoadErrorCallout(message: err) {
                            Task { await load() }
                        }
                    }
                    Section("REST API Health") {
                        LabeledContent("Access mode", value: health.accessMode == .readWrite ? "Read/Write" : "Read-only")
                        LabeledContent("API version", value: health.apiVersion)
                    }
                }
            } else if let err = loadError {
                List {
                    LoadErrorCallout(message: err) {
                        Task { await load() }
                    }
                }
            } else {
                ScrollView {
                    ProgressView("Loading health…")
                        .containerRelativeFrame([.horizontal, .vertical])
                }
            }
        }
        .navigationTitle("API Health")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await load() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .refreshable {
            await load()
        }
        .task { await load() }
    }

    private func load() async {
        guard let api = appEnv.apiClient else { return }
        do {
            appEnv.health = try await api.health()
            loadError = nil
        } catch {
            PeblarErrorPresentation.log(error, context: "HealthView.load")
            loadError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }
}
