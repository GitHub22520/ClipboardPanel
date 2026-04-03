import AppKit
import Foundation

public protocol ClipboardHistoryPersisting {
    func loadItems() throws -> [ClipboardItem]
    func saveItems(_ items: [ClipboardItem]) throws
}

@MainActor
public protocol PanelAnchorResolving {
    func preferredAnchorPoint(fallbackMouseLocation: NSPoint) -> NSPoint
    var canReadTextInsertionPoint: Bool { get }
}

@MainActor
public protocol ClipboardProviding: AnyObject {
    func captureCurrentItem(mode: ClipboardCaptureMode) -> ClipboardItem?
    func write(_ item: ClipboardItem)
}

@MainActor
public protocol ClipboardHistoryStoring: AnyObject {
    var items: [ClipboardItem] { get }
    func add(_ item: ClipboardItem)
    func remove(id: UUID)
    func clear()
    func updateLimit(_ limit: Int)
}

@MainActor
public protocol ClipboardMonitoring: AnyObject {
    func start()
    func stop()
    func captureCurrentContentsIfNeeded()
}

@MainActor
public protocol GlobalHotKeyManaging: AnyObject {
    var onHotKeyPressed: (() -> Void)? { get set }
    var onRegistrationFallback: ((HotKeyConfiguration) -> Void)? { get set }
    func start()
    func stop()
    func update(hotKey: HotKeyConfiguration)
}

public protocol PanelPositioning {
    func frame(for panelSize: NSSize, near mouseLocation: NSPoint) -> NSRect
}
