import Combine
import Foundation

@MainActor
public final class ClipboardHistoryStore: ObservableObject, ClipboardHistoryStoring {
    @Published public private(set) var items: [ClipboardItem]

    private let defaults: UserDefaults
    private let storageKey: String

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = "history.items",
        initialLimit: Int
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
        self.items = Self.loadItems(defaults: defaults, storageKey: storageKey)
        updateLimit(initialLimit)
    }

    public func add(_ item: ClipboardItem) {
        guard !item.payloads.isEmpty else { return }

        var snapshot = items
        snapshot.removeAll { $0.signature == item.signature }
        snapshot.insert(item, at: 0)
        items = snapshot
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
            let data = try JSONEncoder().encode(items)
            defaults.set(data, forKey: storageKey)
        } catch {
            assertionFailure("Failed to persist clipboard history: \(error)")
        }
    }

    private static func loadItems(defaults: UserDefaults, storageKey: String) -> [ClipboardItem] {
        guard let data = defaults.data(forKey: storageKey) else { return [] }

        do {
            return try JSONDecoder().decode([ClipboardItem].self, from: data)
        } catch {
            defaults.removeObject(forKey: storageKey)
            return []
        }
    }
}
