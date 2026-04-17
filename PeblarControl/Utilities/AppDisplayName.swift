import Foundation

/// Resolved display name for the **current target’s** bundle (main app or widget).
/// Matches `CFBundleDisplayName` from localized `InfoPlist.strings`.
enum AppDisplayName {
    static var localized: String {
        if let localized = Bundle.main.localizedInfoDictionary?["CFBundleDisplayName"] as? String,
           !localized.isEmpty {
            return localized
        }
        if let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String,
           !name.isEmpty {
            return name
        }
        return "Control my Peblar"
    }
}
