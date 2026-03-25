import Foundation
import Security

/// Stores and retrieves charger host + password from the iOS Keychain.
/// Items are stored in the shared App Group keychain access group so the
/// widget extension can access the same credentials as the main app.
enum KeychainService {

    private static let service = "com.peblarcontrol.app"
    private static let hostKey = "charger_host"
    private static let passwordKey = "charger_password"
    /// Shared between the main app and widget extension via App Groups.
    private static let accessGroup = "group.com.peblarcontrol.shared"
    /// Readable after first unlock even when the device is locked again — required for widget timeline reloads.
    private static let accessibility: CFString = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

    // MARK: - Save

    static func saveCredentials(_ credentials: ChargerCredentials) {
        save(value: credentials.host, for: hostKey)
        save(value: credentials.password, for: passwordKey)
    }

    private static func save(value: String, for key: String) {
        guard let data = value.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecAttrAccessGroup as String: accessGroup,
        ]
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: accessibility,
        ]

        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = data
            addQuery[kSecAttrAccessible as String] = accessibility
            SecItemAdd(addQuery as CFDictionary, nil)
        }
    }

    /// Updates items saved before keychain accessibility was set (widget could not read them in the background).
    static func upgradeStoredCredentialsAccessibility() {
        upgradeAccessibility(for: hostKey)
        upgradeAccessibility(for: passwordKey)
    }

    private static func upgradeAccessibility(for key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecAttrAccessGroup as String: accessGroup,
        ]
        let attrs: [String: Any] = [kSecAttrAccessible as String: accessibility]
        SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
    }

    // MARK: - Load

    static func loadCredentials() -> ChargerCredentials? {
        guard let host = load(for: hostKey),
              let password = load(for: passwordKey) else { return nil }
        return ChargerCredentials(host: host, password: password)
    }

    private static func load(for key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecAttrAccessGroup as String: accessGroup,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    // MARK: - Delete

    static func deleteCredentials() {
        delete(for: hostKey)
        delete(for: passwordKey)
    }

    private static func delete(for key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecAttrAccessGroup as String: accessGroup,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
