import AppKit
import XCTest
@testable import ClipboardPanelKit

final class PanelPositionerTests: XCTestCase {
    func testFrameIsClampedInsideScreen() {
        let positioner = PanelPositioner(screenProvider: { [] })
        let screenFrame = NSRect(x: 100, y: 100, width: 800, height: 600)

        let frame = positioner.frame(
            for: NSSize(width: 380, height: 420),
            near: NSPoint(x: 880, y: 120),
            within: screenFrame
        )

        XCTAssertGreaterThanOrEqual(frame.minX, screenFrame.minX + 12)
        XCTAssertGreaterThanOrEqual(frame.minY, screenFrame.minY + 12)
        XCTAssertLessThanOrEqual(frame.maxX, screenFrame.maxX - 12)
        XCTAssertLessThanOrEqual(frame.maxY, screenFrame.maxY - 12)
    }
}
