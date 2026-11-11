import SwiftUI

struct EVInterfaceView: View {

    @Environment(AppEnvironment.self) private var appEnv
    @State private var loadError: String?

    var body: some View {
        List {
            if let err = loadError {
                LoadErrorCallout(message: err) {
                    Task { await load() }
                }
            }
            if let ev = appEnv.evInterface {
                Section("Connection State") {
                    LabeledContent("CP state", value: ev.cpState.displayName)
                    if let lock = ev.lockStateDisplay {
                        LabeledContent("Cable lock", value: lock)
                    }
                }

                Section("Charge Current") {
                    LabeledContent("Limit (configured)", value: "\(PeblarMeterNumberFormat.ampsString3(Double(ev.chargeCurrentLimit) / 1000)) A")
                    LabeledContent("Limit (actual)", value: "\(PeblarMeterNumberFormat.ampsString3(Double(ev.chargeCurrentLimitActual) / 1000)) A")
                    LabeledContent("Limited by", value: ev.chargeCurrentLimitSource.rawValue)
                }

                Section("Phase Control") {
                    LabeledContent("Force single phase", value: ev.forceSinglePhase ? "Enabled" : "Disabled")
                }
            } else if loadError == nil {
                Section {
                    ProgressView("Loading EV interface…")
                        .frame(maxWidth: .infinity)
                }
            }

            Section {
                NavigationLink {
                    EVControlView()
                } label: {
                    Label("EV Interface Control", systemImage: "slider.horizontal.3")
                }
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
        .refreshable {
            await load()
        }
        .task { await load() }
    }

    private func load() async {
        guard let api = appEnv.apiClient else { return }
        do {
            appEnv.evInterface = try await api.evInterface()
            loadError = nil
        } catch {
            PeblarErrorPresentation.log(error, context: "EVInterfaceView.load")
            loadError = PeblarErrorPresentation.userFacingMessage(for: error)
        }
    }
}
