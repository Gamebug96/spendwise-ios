import Dependencies
import Foundation
import Security

// MARK: - Client

struct KeychainClient: Sendable {
    var readUserID: @Sendable () -> UUID?
    var saveUserID: @Sendable (UUID) -> Bool
    var deleteUserID: @Sendable () -> Void
}

// MARK: - Live Implementation

extension KeychainClient {
    private nonisolated static let service = "com.gamebug.expmanager.auth"
    private nonisolated static let account = "user_id"
    private nonisolated static let accessGroup = "group.com.gamebug.expmanager"

    nonisolated static func live() -> Self {
        Self(
            readUserID: {
                let query: [String: Any] = [
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrService as String: service,
                    kSecAttrAccount as String: account,
                    kSecAttrAccessGroup as String: accessGroup,
                    kSecReturnData as String: true,
                    kSecMatchLimit as String: kSecMatchLimitOne
                ]

                var result: CFTypeRef?
                let status = SecItemCopyMatching(query as CFDictionary, &result)
                guard status == errSecSuccess,
                      let data = result as? Data,
                      let string = String(data: data, encoding: .utf8) else {
                    return nil
                }
                return UUID(uuidString: string)
            },
            saveUserID: { userID in
                let data = Data(userID.uuidString.utf8)

                // Delete any existing item first
                let deleteQuery: [String: Any] = [
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrService as String: service,
                    kSecAttrAccount as String: account,
                    kSecAttrAccessGroup as String: accessGroup
                ]
                SecItemDelete(deleteQuery as CFDictionary)

                let addQuery: [String: Any] = [
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrService as String: service,
                    kSecAttrAccount as String: account,
                    kSecAttrAccessGroup as String: accessGroup,
                    kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
                    kSecValueData as String: data
                ]

                let status = SecItemAdd(addQuery as CFDictionary, nil)
                return status == errSecSuccess
            },
            deleteUserID: {
                let query: [String: Any] = [
                    kSecClass as String: kSecClassGenericPassword,
                    kSecAttrService as String: service,
                    kSecAttrAccount as String: account,
                    kSecAttrAccessGroup as String: accessGroup
                ]
                SecItemDelete(query as CFDictionary)
            }
        )
    }
}

// MARK: - DependencyKey

private enum KeychainClientKey: DependencyKey {
    nonisolated static var liveValue: KeychainClient { .live() }
    nonisolated static var testValue: KeychainClient {
        let storage = LockIsolated<UUID?>(nil)
        return KeychainClient(
            readUserID: { storage.value },
            saveUserID: { id in
                storage.setValue(id)
                return true
            },
            deleteUserID: { storage.setValue(nil) }
        )
    }
}

extension DependencyValues {
    var keychainClient: KeychainClient {
        get { self[KeychainClientKey.self] }
        set { self[KeychainClientKey.self] = newValue }
    }
}
