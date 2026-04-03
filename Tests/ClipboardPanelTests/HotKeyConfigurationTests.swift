import AppKit
import Carbon
import XCTest
@testable import ClipboardPanelKit

final class HotKeyConfigurationTests: XCTestCase {
    func testDisplayStringUsesMacSymbols() {
        let hotKey = HotKeyConfiguration(
            keyCode: UInt32(kVK_ANSI_V),
            carbonModifiers: UInt32(cmdKey | shiftKey)
        )

        XCTAssertEqual(hotKey.displayString, "⇧⌘V")
    }

    func testCarbonModifiersFromFlags() {
        let flags: NSEvent.ModifierFlags = [.command, .option]
        let modifiers = HotKeyConfiguration.carbonModifiers(from: flags)

        XCTAssertEqual(modifiers, UInt32(cmdKey | optionKey))
    }

    func testModifierOnlyKeyIsRejected() {
        XCTAssertFalse(HotKeyConfiguration.isRecordable(keyCode: UInt32(kVK_Command)))
        XCTAssertTrue(HotKeyConfiguration.isRecordable(keyCode: UInt32(kVK_ANSI_K)))
    }
}
