import Foundation
import XCTest
@testable import ClipboardPanelKit

final class ClipboardItemSearchTests: XCTestCase {
    func testFilterMatchesPreviewTextCaseInsensitively() {
        let items = [
            makeItem(previewText: "Hello World", type: "public.utf8-plain-text"),
            makeItem(previewText: "Another Note", type: "public.rtf")
        ]

        let result = ClipboardItemSearch.filter(items, query: "world")

        XCTAssertEqual(result.map(\.previewText), ["Hello World"])
    }

    func testFilterReturnsAllItemsForEmptyQuery() {
        let items = [
            makeItem(previewText: "One", type: "public.utf8-plain-text"),
            makeItem(previewText: "Two", type: "public.html")
        ]

        let result = ClipboardItemSearch.filter(items, query: "   ")

        XCTAssertEqual(result.count, 2)
    }

    private func makeItem(previewText: String, type: String) -> ClipboardItem {
        ClipboardItem(
            previewText: previewText,
            payloads: [
                ClipboardPayload(
                    typeIdentifier: type,
                    storageKind: .utf8String,
                    data: Data(previewText.utf8)
                )
            ]
        )
    }
}
