import SwiftUI

@main
struct PeblarControlApp: App {

    @State private var appEnv = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appEnv)
                .task {
                    await appEnv.connectWithSavedCredentials()
                }
        }
    }
}
