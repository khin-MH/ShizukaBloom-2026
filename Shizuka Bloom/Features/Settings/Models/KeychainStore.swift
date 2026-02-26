//
//  KeychainStore.swift
//  Shizuka Bloom
//

import Foundation
import Security

enum KeychainStore {

    // MARK: - Save Data
    @discardableResult
    static func saveData(_ data: Data, key: String) -> Bool {
        let query: [String: Any] = baseQuery(key: key)

        // delete old item
        SecItemDelete(query as CFDictionary)

        var addQuery = query
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock

        let status = SecItemAdd(addQuery as CFDictionary, nil)
        if status != errSecSuccess {
            print("❌ Keychain save failed:", status)
        }
        return status == errSecSuccess
    }

    // MARK: - Load Data
    static func loadData(key: String) -> Data? {
        var query: [String: Any] = baseQuery(key: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        if status == errSecSuccess {
            return item as? Data
        } else if status != errSecItemNotFound {
            print("❌ Keychain load failed:", status)
        }
        return nil
    }

    // MARK: - String helpers
    @discardableResult
    static func saveString(_ string: String, key: String) -> Bool {
        guard let data = string.data(using: .utf8) else { return false }
        return saveData(data, key: key)
    }

    static func loadString(key: String) -> String? {
        guard let data = loadData(key: key) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    // MARK: - Delete
    @discardableResult
    static func delete(key: String) -> Bool {
        let query: [String: Any] = baseQuery(key: key)
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    // MARK: - Base Query
    private static func baseQuery(key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "ShizukaBloom.Settings",
            kSecAttrAccount as String: key
        ]
    }
    
    static func remove(_ key: String) {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrAccount as String: key
            ]
            SecItemDelete(query as CFDictionary)
        }
}
