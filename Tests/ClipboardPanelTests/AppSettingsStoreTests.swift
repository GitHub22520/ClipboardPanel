import Carbon
import XCTest
@testable import ClipboardPanelKit

@MainActor
final class AppSettingsStoreTests: XCTestCase {
    func testSettingHistoryCountClampsToMaximumWithoutRecursing() {
        let defaults = makeDefaults()
        let store = AppSettingsStore(defaults: defaults)

        store.maxHistoryItems = 999

        XCTAssertEqual(store.maxHistoryItems, AppSettingsStore.maximumHistoryCount)
        XCTAssertEqual(
            defaults.integer(forKey: "settings.maxHistoryItems"),
            AppSettingsStore.maximumHistoryCount
        )
    }

    func testSettingHistoryCountClampsToMinimumWithoutRecursing() {
        let defaults = makeDefaults()
        let store = AppSettingsStore(defaults: defaults)

        store.maxHistoryItems = 1

        XCTAssertEqual(store.maxHistoryItems, AppSettingsStore.minimumHistoryCount)
        XCTAssertEqual(
            defaults.integer(forKey: "settings.maxHistoryItems"),
            AppSettingsStore.minimumHistoryCount
        )
    }

    func testResetRestoresDefaults() {
        let defaults = makeDefaults()
        let store = AppSettingsStore(defaults: defaults)

        store.maxHistoryItems = 20
        store.captureMode = .richText
        store.hotKey = HotKeyConfiguration(keyCode: 40, carbonModifiers: 256)
        store.storageMode = .memoryOnly
        store.retentionPolicy = .oneHour
        store.filtersSensitiveText = false
        store.panelAnchorMode = .textInsertionPoint
        store.reset()

        XCTAssertEqual(store.maxHistoryItems, 10)
        XCTAssertEqual(store.captureMode, .plainText)
        XCTAssertEqual(store.hotKey, .default)
        XCTAssertEqual(store.storageMode, .persistent)
        XCTAssertEqual(store.retentionPolicy, .never)
        XCTAssertEqual(store.filtersSensitiveText, true)
        XCTAssertEqual(store.panelAnchorMode, .mousePointer)
    }

    func testHotKeyIsPersisted() {
        let defaults = makeDefaults()
        let store = AppSettingsStore(defaults: defaults)
        let hotKey = HotKeyConfiguration(keyCode: 40, carbonModifiers: UInt32(cmdKey | optionKey))

        store.hotKey = hotKey

        let restored = AppSettingsStore(defaults: defaults)
        XCTAssertEqual(restored.hotKey, hotKey)
    }

    func testPrivacySettingsArePersisted() {
        let defaults = makeDefaults()
        let store = AppSettingsStore(defaults: defaults)

        store.storageMode = .memoryOnly
        store.retentionPolicy = .oneDay
        store.filtersSensitiveText = false
        store.panelAnchorMode = .textInsertionPoint

        let restored = AppSettingsStore(defaults: defaults)
        XCTAssertEqual(restored.storageMode, .memoryOnly)
        XCTAssertEqual(restored.retentionPolicy, .oneDay)
        XCTAssertFalse(restored.filtersSensitiveText)
        XCTAssertEqual(restored.panelAnchorMode, .textInsertionPoint)
    }

    func testPanelAnchorModeDefaultsToMousePointer() {
        let defaults = makeDefaults()

        let store = AppSettingsStore(defaults: defaults)

        XCTAssertEqual(store.panelAnchorMode, .mousePointer)
    }

    private func makeDefaults() -> UserDefaults {
        let suiteName = "\(#file)-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }
}
