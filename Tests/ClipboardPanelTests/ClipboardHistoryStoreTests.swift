import XCTest
@testable import ClipboardPanelKit

@MainActor
final class ClipboardHistoryStoreTests: XCTestCase {
    func testAddingDuplicateMovesItemToFront() {
        let store = ClipboardHistoryStore(
            persistence: InMemoryHistoryPersistence(),
            initialLimit: 10
        )
        let first = makeItem(text: "hello")
        let second = makeItem(text: "world")

        store.add(first)
        store.add(second)
        store.add(first)

        XCTAssertEqual(store.items.count, 2)
        XCTAssertEqual(store.items.first?.previewText, "hello")
    }

    func testUpdateLimitTrimsHistory() {
        let store = ClipboardHistoryStore(
            persistence: InMemoryHistoryPersistence(),
            initialLimit: 10
        )

        store.add(makeItem(text: "1"))
        store.add(makeItem(text: "2"))
        store.add(makeItem(text: "3"))

        store.updateLimit(2)

        XCTAssertEqual(store.items.map(\.previewText), ["3", "2"])
    }

    func testMemoryOnlyModeDoesNotWriteItemsToPersistence() throws {
        let persistence = InMemoryHistoryPersistence()
        let store = ClipboardHistoryStore(
            persistence: persistence,
            storageMode: .memoryOnly,
            initialLimit: 10
        )

        store.add(makeItem(text: "volatile"))

        XCTAssertEqual(store.items.count, 1)
        XCTAssertTrue(try persistence.loadItems().isEmpty)
    }

    func testRetentionPolicyPrunesExpiredItems() {
        let persistence = InMemoryHistoryPersistence()
        let referenceDate = Date()
        let oldItem = ClipboardItem(
            createdAt: referenceDate.addingTimeInterval(-(2 * 60 * 60)),
            previewText: "old",
            payloads: [makePayload(text: "old")]
        )
        let freshItem = ClipboardItem(
            createdAt: referenceDate.addingTimeInterval(-(20 * 60)),
            previewText: "fresh",
            payloads: [makePayload(text: "fresh")]
        )
        persistence.seed([oldItem, freshItem])

        let store = ClipboardHistoryStore(
            persistence: persistence,
            retentionPolicy: .never,
            initialLimit: 10
        )

        store.updateRetentionPolicy(.oneHour)
        store.pruneExpiredItems(referenceDate: referenceDate)

        XCTAssertEqual(store.items.map(\.previewText), ["fresh"])
    }

    private func makeItem(text: String) -> ClipboardItem {
        ClipboardItem(
            previewText: text,
            payloads: [makePayload(text: text)]
        )
    }

    private func makePayload(text: String) -> ClipboardPayload {
        ClipboardPayload(
            typeIdentifier: "public.utf8-plain-text",
            storageKind: .utf8String,
            data: Data(text.utf8)
        )
    }
}

private final class InMemoryHistoryPersistence: ClipboardHistoryPersisting {
    private var items: [ClipboardItem] = []

    func loadItems() throws -> [ClipboardItem] {
        items
    }

    func saveItems(_ items: [ClipboardItem]) throws {
        self.items = items
    }

    func seed(_ items: [ClipboardItem]) {
        self.items = items
    }
}
