import MessageUI
import SwiftUI

/// Presents `MFMailComposeViewController` for sending support email with pre-filled fields.
struct MailComposeView: UIViewControllerRepresentable {

    @Environment(\.dismiss) private var dismiss

    let recipients: [String]
    let subject: String
    let body: String

    func makeCoordinator() -> Coordinator {
        Coordinator(onDone: { dismiss() })
    }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let mail = MFMailComposeViewController()
        mail.mailComposeDelegate = context.coordinator
        mail.setToRecipients(recipients)
        mail.setSubject(subject)
        mail.setMessageBody(body, isHTML: false)
        return mail
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        private let onDone: () -> Void

        init(onDone: @escaping () -> Void) {
            self.onDone = onDone
        }

        func mailComposeController(
            _ controller: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error: Error?
        ) {
            onDone()
        }
    }
}
