import Foundation
import XCTest
@testable import ClipboardPanelKit

final class EncryptedClipboardHistoryPersistenceTests: XCTestCase {
    func testSaveAndLoadRoundTripWithoutPlaintextLeak() throws {
        let directory = makeTemporaryDirectory()
        let fileURL = directory.appendingPathComponent("history.enc")
        let keyStore = FixedSecretKeyStore()
        let persistence = EncryptedClipboardHistoryPersistence(
            fileURL: fileURL,
            keyStore: keyStore
        )
        let items = [makeItem(text: "super secret token")]

        try persistence.saveItems(items)
        let restored = try persistence.loadItems()
        let rawFile = try Data(contentsOf: fileURL)

        XCTAssertEqual(restored, items)
        XCTAssertFalse(String(decoding: rawFile, as: UTF8.self).contains("super secret token"))
    }

    func testMigratesLegacyUserDefaultsHistoryIntoEncryptedFile() throws {
        let directory = makeTemporaryDirectory()
        let fileURL = directory.appendingPathComponent("history.enc")
        let defaults = makeDefaults()
        let legacyItems = [makeItem(text: "legacy item")]
        let legacyData = try JSONEncoder().encode(legacyItems)
        defaults.set(legacyData, forKey: "history.items")

        let legacySource = UserDefaultsLegacyClipboardHistorySource(
            defaults: defaults,
            storageKey: "history.items"
        )
        let persistence = EncryptedClipboardHistoryPersistence(
            fileURL: fileURL,
            keyStore: FixedSecretKeyStore(),
            legacySource: legacySource
        )

        let restored = try persistence.loadItems()

        XCTAssertEqual(restored, legacyItems)
        XCTAssertNotNil(try? Data(contentsOf: fileURL))
        XCTAssertNil(defaults.data(forKey: "history.items"))
    }

    private func makeItem(text: String) -> ClipboardItem {
        ClipboardItem(
            previewText: text,
            payloads: [
                ClipboardPayload(
                    typeIdentifier: "public.utf8-plain-text",
                    storageKind: .utf8String,
                    data: Data(text.utf8)
                )
            ]
        )
    }

    private func makeTemporaryDirectory() -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func makeDefaults() -> UserDefaults {
        let suiteName = "\(#file)-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }
}

private struct FixedSecretKeyStore: SecretKeyStoring {
    func loadOrCreateKeyData() throws -> Data {
        Data(repeating: 7, count: 32)
    }
}
