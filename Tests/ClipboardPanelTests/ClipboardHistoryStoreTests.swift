import XCTest
@testable import ClipboardPanelKit

@MainActor
final class ClipboardHistoryStoreTests: XCTestCase {
    func testAddingDuplicateMovesItemToFront() {
        let defaults = makeDefaults()
        let store = ClipboardHistoryStore(defaults: defaults, initialLimit: 10)
        let first = makeItem(text: "hello")
        let second = makeItem(text: "world")

        store.add(first)
        store.add(second)
        store.add(first)

        XCTAssertEqual(store.items.count, 2)
        XCTAssertEqual(store.items.first?.previewText, "hello")
    }

    func testUpdateLimitTrimsHistory() {
        let defaults = makeDefaults()
        let store = ClipboardHistoryStore(defaults: defaults, initialLimit: 10)

        store.add(makeItem(text: "1"))
        store.add(makeItem(text: "2"))
        store.add(makeItem(text: "3"))

        store.updateLimit(2)

        XCTAssertEqual(store.items.map(\.previewText), ["3", "2"])
    }

    private func makeDefaults() -> UserDefaults {
        let suiteName = "\(#file)-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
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
}
