import SwiftUI

struct HealthView: View {

    @Environment(AppEnvironment.self) private var appEnv

    var body: some View {
        Group {
            if let health = appEnv.health {
                List {
                    Section("REST API Health") {
                        LabeledContent("Access mode", value: health.accessMode == .readWrite ? "Read/Write" : "Read-only")
                        LabeledContent("API version", value: health.apiVersion)
                    }
                }
            } else {
                ProgressView("Loading health…")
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
        .task { await load() }
    }

    private func load() async {
        guard let api = appEnv.apiClient else { return }
        appEnv.health = try? await api.health()
    }
}
