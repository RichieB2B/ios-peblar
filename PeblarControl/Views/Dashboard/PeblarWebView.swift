import SwiftUI
import WebKit

// MARK: - WebView wrapper

struct PeblarWebView: UIViewRepresentable {

    let host: String

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator

        let targetURL = URL(string: "http://\(host)/")!
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore

        // Copy all matching cookies from Foundation's shared storage (used by
        // PeblarSession) into WKWebView's isolated cookie store, then load.
        let cookies = HTTPCookieStorage.shared.cookies(for: targetURL) ?? []
        let group = DispatchGroup()
        for cookie in cookies {
            group.enter()
            cookieStore.setCookie(cookie) { group.leave() }
        }
        group.notify(queue: .main) {
            webView.load(URLRequest(url: targetURL))
        }

        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {}
}

// MARK: - Sheet container with toolbar

struct PeblarWebSheet: View {

    let host: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PeblarWebView(host: host)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle("Peblar web interface")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }
                    }
                }
        }
    }
}
