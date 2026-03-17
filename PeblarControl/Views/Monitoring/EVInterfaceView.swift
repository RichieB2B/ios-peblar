import SwiftUI

struct EVInterfaceView: View {

    @Environment(AppEnvironment.self) private var appEnv

    var body: some View {
        Group {
            if let ev = appEnv.evInterface {
                List {
                    Section("Connection State") {
                        LabeledContent("CP state", value: ev.cpState.displayName)
                    }

                    Section("Charge Current") {
                        LabeledContent("Limit (configured)", value: String(format: "%.3f A", Double(ev.chargeCurrentLimit) / 1000))
                        LabeledContent("Limit (actual)", value: String(format: "%.3f A", Double(ev.chargeCurrentLimitActual) / 1000))
                        LabeledContent("Limited by", value: ev.chargeCurrentLimitSource.rawValue)
                    }

                    Section("Phase Control") {
                        LabeledContent("Force single phase", value: ev.forceSinglePhase ? "Enabled" : "Disabled")
                    }
                }
            } else {
                ProgressView("Loading EV interface…")
            }
        }
        .navigationTitle("EV Interface")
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
        appEnv.evInterface = try? await api.evInterface()
    }
}
