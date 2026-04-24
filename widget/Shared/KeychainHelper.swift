import Foundation
import Security

/// Thin wrapper around the macOS Keychain for storing the user's T212
/// API credentials. Stores a single generic-password item whose value is
/// "apiKey:apiSecret" encoded as UTF-8 bytes.
///
/// Credentials live in the user's default login keychain and are NOT
/// shared with any other app, keychain group, or the Node.js tray app.
enum KeychainHelper {
    private static let service = "com.michqo.t212.companion"
    private static let account = "t212-credentials"
    /// Fully-qualified keychain access group (Team ID prefix required by AMFI).
    /// Both targets declare this in their entitlements so the OS treats them
    /// as a single trust boundary with no per-access prompt.
    private static let accessGroup = "2X73H29AB4.com.michqo.t212.shared"

    enum KeychainError: Error {
        case encodingFailed
        case unexpectedStatus(OSStatus)
    }

    /// Stores the credentials, replacing any existing entry.
    static func save(apiKey: String, apiSecret: String) throws {
        let combined = "\(apiKey):\(apiSecret)"
        guard let data = combined.data(using: .utf8) else {
            throw KeychainError.encodingFailed
        }

        // Delete any existing item first - SecItemUpdate is finicky on macOS.
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessGroup as String: accessGroup,
        ]
        SecItemDelete(deleteQuery as CFDictionary)

        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessGroup as String: accessGroup,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]

        let status = SecItemAdd(addQuery as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.unexpectedStatus(status)
        }
    }

    /// Reads credentials from the Keychain. Returns nil if none stored.
    static func read() -> (apiKey: String, apiSecret: String)? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessGroup as String: accessGroup,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
            let data = item as? Data,
            let combined = String(data: data, encoding: .utf8)
        else {
            return nil
        }

        // The secret itself can contain colons, so only split on the first one.
        guard let separator = combined.firstIndex(of: ":") else { return nil }
        let key = String(combined[..<separator])
        let secret = String(combined[combined.index(after: separator)...])
        guard !key.isEmpty, !secret.isEmpty else { return nil }
        return (key, secret)
    }

    /// Removes stored credentials. Safe to call when nothing is stored.
    static func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecAttrAccessGroup as String: accessGroup,
        ]
        SecItemDelete(query as CFDictionary)
    }

    // MARK: - Shared preferences

    /// Stores a small UTF-8 string value under the shared access group so
    /// both the companion app and the widget extension can read it.
    /// Used for non-secret settings like the selected display period.
    static func savePreference(key: String, value: String) {
        guard let data = value.data(using: .utf8) else { return }

        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.michqo.t212.prefs",
            kSecAttrAccount as String: key,
            kSecAttrAccessGroup as String: accessGroup,
        ]
        SecItemDelete(deleteQuery as CFDictionary)

        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.michqo.t212.prefs",
            kSecAttrAccount as String: key,
            kSecAttrAccessGroup as String: accessGroup,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]
        SecItemAdd(addQuery as CFDictionary, nil)
    }

    /// Reads a previously stored preference string. Returns nil if not set.
    static func readPreference(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "com.michqo.t212.prefs",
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
}
