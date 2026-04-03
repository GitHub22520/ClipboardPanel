import CryptoKit
import Foundation
import Security

public protocol SecretKeyStoring {
    func loadOrCreateKeyData() throws -> Data
}

public protocol LegacyClipboardHistorySourcing {
    func loadLegacyItems() -> [ClipboardItem]?
    func removeLegacyItems()
}

public final class EncryptedClipboardHistoryPersistence: ClipboardHistoryPersisting {
    private struct Envelope: Codable {
        let version: Int
        let combinedSealedBox: Data
    }

    public enum PersistenceError: Error {
        case missingCiphertext
        case invalidCiphertext
        case keyGenerationFailed(OSStatus)
        case keychainFailure(OSStatus)
    }

    private let fileURL: URL
    private let fileManager: FileManager
    private let keyStore: SecretKeyStoring
    private let legacySource: LegacyClipboardHistorySourcing?

    public init(
        fileURL: URL,
        fileManager: FileManager = .default,
        keyStore: SecretKeyStoring,
        legacySource: LegacyClipboardHistorySourcing? = nil
    ) {
        self.fileURL = fileURL
        self.fileManager = fileManager
        self.keyStore = keyStore
        self.legacySource = legacySource
    }

    public func loadItems() throws -> [ClipboardItem] {
        if fileManager.fileExists(atPath: fileURL.path()) {
            let encryptedData = try Data(contentsOf: fileURL)
            return try decryptItems(from: encryptedData)
        }

        guard let legacyItems = legacySource?.loadLegacyItems() else {
            return []
        }

        try saveItems(legacyItems)
        legacySource?.removeLegacyItems()
        return legacyItems
    }

    public func saveItems(_ items: [ClipboardItem]) throws {
        if items.isEmpty {
            try removePersistedFileIfNeeded()
            legacySource?.removeLegacyItems()
            return
        }

        let plainData = try JSONEncoder().encode(items)
        let key = SymmetricKey(data: try keyStore.loadOrCreateKeyData())
        let sealedBox = try AES.GCM.seal(plainData, using: key)

        guard let combined = sealedBox.combined else {
            throw PersistenceError.missingCiphertext
        }

        let envelope = Envelope(version: 1, combinedSealedBox: combined)
        let encryptedData = try JSONEncoder().encode(envelope)

        try ensureParentDirectory()
        try encryptedData.write(to: fileURL, options: .atomic)
        try fileManager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path())
        legacySource?.removeLegacyItems()
    }

    private func decryptItems(from encryptedData: Data) throws -> [ClipboardItem] {
        let envelope = try JSONDecoder().decode(Envelope.self, from: encryptedData)
        let key = SymmetricKey(data: try keyStore.loadOrCreateKeyData())
        let sealedBox = try AES.GCM.SealedBox(combined: envelope.combinedSealedBox)
        let plainData = try AES.GCM.open(sealedBox, using: key)
        return try JSONDecoder().decode([ClipboardItem].self, from: plainData)
    }

    private func ensureParentDirectory() throws {
        let directoryURL = fileURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
    }

    private func removePersistedFileIfNeeded() throws {
        if fileManager.fileExists(atPath: fileURL.path()) {
            try fileManager.removeItem(at: fileURL)
        }
    }
}

public final class KeychainSecretStore: SecretKeyStoring {
    private let service: String
    private let account: String

    public init(service: String, account: String) {
        self.service = service
        self.account = account
    }

    public func loadOrCreateKeyData() throws -> Data {
        if let existingKey = try loadKeyData() {
            return existingKey
        }

        let newKey = try makeRandomKeyData()
        return try saveKeyData(newKey)
    }

    private func loadKeyData() throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)

        switch status {
        case errSecSuccess:
            return item as? Data
        case errSecItemNotFound:
            return nil
        default:
            throw EncryptedClipboardHistoryPersistence.PersistenceError.keychainFailure(status)
        }
    }

    private func saveKeyData(_ data: Data) throws -> Data {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data
        ]

        let status = SecItemAdd(query as CFDictionary, nil)

        switch status {
        case errSecSuccess:
            return data
        case errSecDuplicateItem:
            if let existingKey = try loadKeyData() {
                return existingKey
            }
            throw EncryptedClipboardHistoryPersistence.PersistenceError.keychainFailure(status)
        default:
            throw EncryptedClipboardHistoryPersistence.PersistenceError.keychainFailure(status)
        }
    }

    private func makeRandomKeyData() throws -> Data {
        var buffer = [UInt8](repeating: 0, count: 32)
        let status = SecRandomCopyBytes(kSecRandomDefault, buffer.count, &buffer)

        guard status == errSecSuccess else {
            throw EncryptedClipboardHistoryPersistence.PersistenceError.keyGenerationFailed(status)
        }

        return Data(buffer)
    }
}

public final class UserDefaultsLegacyClipboardHistorySource: LegacyClipboardHistorySourcing {
    private let defaults: UserDefaults
    private let storageKey: String

    public init(defaults: UserDefaults, storageKey: String) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func loadLegacyItems() -> [ClipboardItem]? {
        guard let data = defaults.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode([ClipboardItem].self, from: data)
    }

    public func removeLegacyItems() {
        defaults.removeObject(forKey: storageKey)
    }
}
