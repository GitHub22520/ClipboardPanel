import AppKit
import XCTest
@testable import ClipboardPanelKit

@MainActor
final class PanelAnchorResolverTests: XCTestCase {
    func testMousePointerModeUsesMouseLocation() {
        let defaults = makeDefaults()
        let settingsStore = AppSettingsStore(defaults: defaults)
        settingsStore.panelAnchorMode = .mousePointer

        let resolver = PanelAnchorResolver(
            settingsStore: settingsStore,
            textInsertionLocator: StubTextInsertionLocator(
                isAccessibilityTrusted: true,
                insertionPoint: NSPoint(x: 50, y: 60)
            )
        )

        let point = resolver.preferredAnchorPoint(fallbackMouseLocation: NSPoint(x: 10, y: 20))

        XCTAssertEqual(point, NSPoint(x: 10, y: 20))
    }

    func testTextInsertionModeUsesInsertionPointWhenAvailable() {
        let defaults = makeDefaults()
        let settingsStore = AppSettingsStore(defaults: defaults)
        settingsStore.panelAnchorMode = .textInsertionPoint

        let resolver = PanelAnchorResolver(
            settingsStore: settingsStore,
            textInsertionLocator: StubTextInsertionLocator(
                isAccessibilityTrusted: true,
                insertionPoint: NSPoint(x: 120, y: 220)
            )
        )

        let point = resolver.preferredAnchorPoint(fallbackMouseLocation: NSPoint(x: 10, y: 20))

        XCTAssertEqual(point, NSPoint(x: 120, y: 220))
        XCTAssertTrue(resolver.canReadTextInsertionPoint)
    }

    func testTextInsertionModeFallsBackToMouseLocationWhenUnavailable() {
        let defaults = makeDefaults()
        let settingsStore = AppSettingsStore(defaults: defaults)
        settingsStore.panelAnchorMode = .textInsertionPoint

        let resolver = PanelAnchorResolver(
            settingsStore: settingsStore,
            textInsertionLocator: StubTextInsertionLocator(
                isAccessibilityTrusted: false,
                insertionPoint: nil
            )
        )

        let point = resolver.preferredAnchorPoint(fallbackMouseLocation: NSPoint(x: 10, y: 20))

        XCTAssertEqual(point, NSPoint(x: 10, y: 20))
        XCTAssertFalse(resolver.canReadTextInsertionPoint)
    }

    private func makeDefaults() -> UserDefaults {
        let suiteName = "\(#file)-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }
}

private struct StubTextInsertionLocator: TextInsertionLocating {
    let isAccessibilityTrusted: Bool
    let insertionPoint: NSPoint?

    func currentInsertionPoint() -> NSPoint? {
        insertionPoint
    }
}
