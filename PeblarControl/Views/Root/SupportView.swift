import MessageUI
import PeblarCore
import SwiftUI

private let supportEmailAddress = "support@peblarcontrol.com"
private let supportEmailSubject = "Application logs"

struct SupportView: View {

    @State private var userMessage = ""
    @State private var showMailComposer = false
    @State private var showMailUnavailableAlert = false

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
        let versionBlock = appVersionBlock()
        let separator = String(localized: "--- Application logs ---")
        let middle = "\(versionBlock)\n\n\(separator)\n\n\(logs)"
        if trimmed.isEmpty {
            return middle
        }
        return "\(trimmed)\n\n\(middle)"
    }

    private func appVersionBlock() -> String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return String(
            format: String(
                localized: "App version: %@ (build %@)",
                comment: "Support email body between user message and logs; arguments are marketing version and build number"
            ),
            version,
            build
        )
    }
}
