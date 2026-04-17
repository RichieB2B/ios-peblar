import SwiftUI

/// Shared header for the connect screen and launch splash (same layout as the top of `ConnectView`).
struct PeblarConnectHeaderView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "ev.charger.fill")
                .font(.system(size: 64))
                .foregroundStyle(Color("BrandOrange"))
                .padding(.top, 40)

            Text(verbatim: AppDisplayName.localized)
                .font(.largeTitle.bold())

            Text("Connect to your Peblar EV charger")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 40)
    }
}
