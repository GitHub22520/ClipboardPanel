import Combine
import Foundation

@MainActor
public final class ClipboardHistoryStore: ObservableObject, ClipboardHistoryStoring {
    @Published public private(set) var items: [ClipboardItem]

    private let persistence: ClipboardHistoryPersisting
    private var storageMode: ClipboardStorageMode
    private var retentionPolicy: ClipboardRetentionPolicy

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = "history.items",
        persistence: ClipboardHistoryPersisting? = nil,
        storageMode: ClipboardStorageMode = .persistent,
        retentionPolicy: ClipboardRetentionPolicy = .never,
        initialLimit: Int
    ) {
        self.storageMode = storageMode
        self.retentionPolicy = retentionPolicy
        self.persistence = persistence ?? Self.makeDefaultPersistence(
            defaults: defaults,
            storageKey: storageKey
        )
        if storageMode == .persistent {
            self.items = Self.loadItems(persistence: self.persistence)
        } else {
            self.items = []
        }
        pruneExpiredItems()
        updateLimit(initialLimit)
    }

    public func add(_ item: ClipboardItem) {
        guard !item.payloads.isEmpty else { return }
        pruneExpiredItems()

        var snapshot = items
        snapshot.removeAll { $0.signature == item.signature }
        snapshot.insert(item, at: 0)
        items = snapshot
        persist()
    }

    public func updateStorageMode(_ mode: ClipboardStorageMode) {
        storageMode = mode
        persist()
    }

    public func updateRetentionPolicy(_ policy: ClipboardRetentionPolicy) {
        retentionPolicy = policy
        pruneExpiredItems()
    }

    public func pruneExpiredItems(referenceDate: Date = Date()) {
        guard let interval = retentionPolicy.interval else { return }

        let cutoffDate = referenceDate.addingTimeInterval(-interval)
        let filtered = items.filter { $0.createdAt >= cutoffDate }

        guard filtered.count != items.count else { return }
        items = filtered
        persist()
    }

    public func clear() {
        items.removeAll()
        persist()
    }

    public func remove(id: UUID) {
        items.removeAll { $0.id == id }
        persist()
    }

    public func updateLimit(_ limit: Int) {
        let safeLimit = max(limit, 1)

        if items.count > safeLimit {
            items = Array(items.prefix(safeLimit))
        }

        persist()
    }

    public func item(at index: Int) -> ClipboardItem? {
        guard items.indices.contains(index) else { return nil }
        return items[index]
    }

    private func persist() {
        do {
            if storageMode == .memoryOnly {
                try persistence.saveItems([])
            } else {
                try persistence.saveItems(items)
            }
        } catch {
            assertionFailure("Failed to persist clipboard history: \(error)")
        }
    }

    private static func loadItems(persistence: ClipboardHistoryPersisting) -> [ClipboardItem] {
        do {
            return try persistence.loadItems()
        } catch {
            return []
        }
    }

    private static func makeDefaultPersistence(
        defaults: UserDefaults,
        storageKey: String
    ) -> ClipboardHistoryPersisting {
        let appIdentifier = Bundle.main.bundleIdentifier ?? "ClipboardPanel"
        let supportDirectory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        let fileURL = supportDirectory
            .appendingPathComponent(appIdentifier, isDirectory: true)
            .appendingPathComponent("history.enc", isDirectory: false)

        let keyStore = KeychainSecretStore(
            service: appIdentifier,
            account: "clipboard-history-key"
        )
        let legacySource = UserDefaultsLegacyClipboardHistorySource(
            defaults: defaults,
            storageKey: storageKey
        )

        return EncryptedClipboardHistoryPersistence(
            fileURL: fileURL,
            keyStore: keyStore,
            legacySource: legacySource
        )
    }
}
