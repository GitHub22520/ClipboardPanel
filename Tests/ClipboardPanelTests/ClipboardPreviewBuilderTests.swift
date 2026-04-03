import AppKit
import XCTest
@testable import ClipboardPanelKit

final class ClipboardPreviewBuilderTests: XCTestCase {
    func testPlainTextPayloadProducesPlainTextPreview() {
        let item = ClipboardItem(
            previewText: "hello",
            payloads: [
                ClipboardPayload(
                    typeIdentifier: NSPasteboard.PasteboardType.string.rawValue,
                    storageKind: .utf8String,
                    data: Data("hello world".utf8)
                )
            ]
        )

        let builder = ClipboardPreviewBuilder()
        let content = builder.makePreviewContent(for: item)

        guard case .plainText(let text) = content else {
            return XCTFail("Expected plain text preview")
        }

        XCTAssertEqual(text, "hello world")
    }

    func testRTFPayloadProducesAttributedTextPreview() throws {
        let attributedString = NSAttributedString(
            string: "Styled",
            attributes: [.font: NSFont.boldSystemFont(ofSize: 14)]
        )
        let rtfData = try XCTUnwrap(attributedString.rtf(from: NSRange(location: 0, length: attributedString.length)))
        let item = ClipboardItem(
            previewText: "Styled",
            payloads: [
                ClipboardPayload(
                    typeIdentifier: NSPasteboard.PasteboardType.rtf.rawValue,
                    storageKind: .rawData,
                    data: rtfData
                )
            ]
        )

        let builder = ClipboardPreviewBuilder()
        let content = builder.makePreviewContent(for: item)

        guard case .attributedText(let text) = content else {
            return XCTFail("Expected attributed text preview")
        }

        XCTAssertEqual(text.string, "Styled")
    }
}
