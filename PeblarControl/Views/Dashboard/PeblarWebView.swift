import Combine
import SwiftUI
import WebKit

// MARK: - Load state (sheet)

@MainActor
final class PeblarWebSheetModel: ObservableObject {

    enum Phase: Equatable {
        case loading
        case loaded
        case failed(String)
    }

    @Published private(set) var phase: Phase = .loading
    private(set) var reloadGeneration = 0

    func beginLoad() {
        phase = .loading
    }

    func markLoaded() {
        phase = .loaded
    }

    func markFailed(_ message: String) {
        phase = .failed(message)
    }

    func retry() {
        reloadGeneration += 1
        phase = .loading
    }
}

// MARK: - WebView wrapper

struct PeblarWebView: UIViewRepresentable {

    let host: String
    @ObservedObject var model: PeblarWebSheetModel

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model, host: host)
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator
        context.coordinator.webView = webView
        context.coordinator.appliedReloadGeneration = model.reloadGeneration
        Self.enqueueLoad(host: host, webView: webView, model: model)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.model = model
        context.coordinator.host = host
        if context.coordinator.appliedReloadGeneration != model.reloadGeneration {
            context.coordinator.appliedReloadGeneration = model.reloadGeneration
            Self.enqueueLoad(host: host, webView: webView, model: model)
        }
    }

    private static func enqueueLoad(host: String, webView: WKWebView, model: PeblarWebSheetModel) {
        model.beginLoad()

        guard let targetURL = URL(string: "http://\(host)/") else {
            model.markFailed("Invalid charger address.")
            return
        }

        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let cookies = HTTPCookieStorage.shared.cookies(for: targetURL) ?? []
        let group = DispatchGroup()
        for cookie in cookies {
            group.enter()
            cookieStore.setCookie(cookie) { group.leave() }
        }
        group.notify(queue: .main) {
            webView.load(URLRequest(url: targetURL))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate {

        var model: PeblarWebSheetModel
        var host: String
        var appliedReloadGeneration: Int = 0
        weak var webView: WKWebView?

        init(model: PeblarWebSheetModel, host: String) {
            self.model = model
            self.host = host
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationResponse: WKNavigationResponse,
            decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
        ) {
            if let http = navigationResponse.response as? HTTPURLResponse, http.statusCode >= 400 {
                let message = "The charger web interface returned HTTP \(http.statusCode)."
                PeblarErrorPresentation.log(
                    PeblarHTTPWebError(statusCode: http.statusCode),
                    context: "PeblarWebView.httpResponse"
                )
                Task { @MainActor in
                    model.markFailed(message)
                }
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { @MainActor in
                model.markLoaded()
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleLoadError(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleLoadError(error)
        }

        private func handleLoadError(_ error: Error) {
            let ns = error as NSError
            if ns.domain == NSURLErrorDomain, ns.code == NSURLErrorCancelled {
                return
            }
            PeblarErrorPresentation.log(error, context: "PeblarWebView.navigation")
            let message = PeblarErrorPresentation.userFacingMessage(for: error)
            Task { @MainActor in
                model.markFailed(message)
            }
        }
    }
}

/// Wrapper for logging non-`PeblarError` HTTP failures from the web view.
private struct PeblarHTTPWebError: LocalizedError {
    let statusCode: Int
    var errorDescription: String? { "HTTP \(statusCode)" }
}

// MARK: - Sheet container with toolbar

struct PeblarWebSheet: View {

    let host: String
    @StateObject private var webModel = PeblarWebSheetModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                PeblarWebView(host: host, model: webModel)
                    .ignoresSafeArea(edges: .bottom)

                switch webModel.phase {
                case .loading:
                    ProgressView("Loading web interface…")
                        .padding(24)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                case .failed(let message):
                    ContentUnavailableView {
                        Label("Could not load", systemImage: "exclamationmark.triangle.fill")
                    } description: {
                        Text(message)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                    } actions: {
                        Button("Retry") {
                            webModel.retry()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                    .background(.background.opacity(0.95))
                case .loaded:
                    EmptyView()
                }
            }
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
