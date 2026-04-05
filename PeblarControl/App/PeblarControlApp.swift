import PeblarCore
import SwiftUI
import UIKit

@main
struct PeblarControlApp: App {

    @State private var appEnv = AppEnvironment()
    @State private var showSplash = true

    init() {
        WidgetBackgroundRefresh.register()
        ApplicationLogStore.recordSessionStart()
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environment(appEnv)
                    .opacity(showSplash ? 0 : 1)

                if showSplash {
                    VStack(spacing: 0) {
                        PeblarConnectHeaderView()
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(uiColor: .systemBackground))
                    .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.25), value: showSplash)
            .task {
                KeychainService.upgradeStoredCredentialsAccessibility()
                await appEnv.connectWithSavedCredentials()
                WidgetBackgroundRefresh.schedule()
                showSplash = false
            }
        }
    }
}
