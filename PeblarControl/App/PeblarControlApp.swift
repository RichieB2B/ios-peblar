import SwiftUI

@main
struct PeblarControlApp: App {

    @State private var appEnv = AppEnvironment()

    init() {
        WidgetBackgroundRefresh.register()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appEnv)
                .task {
                    KeychainService.upgradeStoredCredentialsAccessibility()
                    await appEnv.connectWithSavedCredentials()
                    WidgetBackgroundRefresh.schedule()
                }
        }
    }
}
