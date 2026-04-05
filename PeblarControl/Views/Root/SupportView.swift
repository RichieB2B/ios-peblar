import MessageUI
import PeblarCore
import SwiftUI

private let supportEmailAddress = "support@peblarcontrol.com"
private let supportEmailSubject = "Application logs"

struct SupportView: View {

    /// Invoked from the leading toolbar (e.g. switch to Dashboard tab, or dismiss a sheet).
    let onBack: () -> Void

    @State private var userMessage = ""
    @State private var showMailComposer = false
    @State private var showMailUnavailableAlert = false
    @FocusState private var isMessageFieldFocused: Bool

    var body: some View {
        Form {
            Section {
                Text(String(localized: "Add an optional question or message. Your email app will open so you can review and send."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section(String(localized: "Your message")) {
                TextField(String(localized: "Optional details for support…"), text: $userMessage, axis: .vertical)
                    .lineLimit(4...12)
                    .focused($isMessageFieldFocused)
            }

            Section {
                Button {
                    if MFMailComposeViewController.canSendMail() {
                        showMailComposer = true
                    } else {
                        showMailUnavailableAlert = true
                    }
                } label: {
                    Label(String(localized: "Email application logs"), systemImage: "envelope.fill")
                }
            }
        }
        .navigationTitle(String(localized: "Support"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    isMessageFieldFocused = false
                    onBack()
                } label: {
                    Image(systemName: "chevron.backward")
                }
                .accessibilityLabel(String(localized: "Back"))
            }
        }
        .sheet(isPresented: $showMailComposer) {
            MailComposeView(
                recipients: [supportEmailAddress],
                subject: supportEmailSubject,
                body: composedEmailBody()
            )
        }
        .alert(String(localized: "Mail not configured"), isPresented: $showMailUnavailableAlert) {
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text(String(localized: "Add an email account in the Mail app (or Settings → Mail) to send logs from this screen."))
        }
    }

    private func composedEmailBody() -> String {
        let trimmed = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        let logs = ApplicationLogStore.exportText()
        let separator = String(localized: "--- Application logs ---")
        if trimmed.isEmpty {
            return "\(separator)\n\n\(logs)"
        }
        return "\(trimmed)\n\n\(separator)\n\n\(logs)"
    }
}
