import AppKit
import Foundation

@MainActor
public final class ClipboardPanelController: NSWindowController, NSWindowDelegate {
    public var onItemChosen: ((ClipboardItem) -> Void)?
    public var onClearAll: (() -> Void)?

    private let contentController: ClipboardPanelContentViewController
    private let positioner: PanelPositioning
    private let anchorResolver: PanelAnchorResolving
    private let panelSize = NSSize(width: 420, height: 470)
    private var isPanelPresented = false

    public init(
        historyStore: ClipboardHistoryStore,
        settingsStore: AppSettingsStore,
        positioner: PanelPositioning,
        anchorResolver: PanelAnchorResolving
    ) {
        self.contentController = ClipboardPanelContentViewController(
            historyStore: historyStore,
            settingsStore: settingsStore
        )
        self.positioner = positioner
        self.anchorResolver = anchorResolver

        let panel = ClipboardFloatingPanel(
            contentRect: NSRect(origin: .zero, size: panelSize),
            styleMask: [.titled, .fullSizeContentView, .utilityWindow],
            backing: .buffered,
            defer: false
        )

        panel.isReleasedWhenClosed = false
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .windowBackgroundColor
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.standardWindowButton(.zoomButton)?.isHidden = true
        panel.standardWindowButton(.miniaturizeButton)?.isHidden = true

        super.init(window: panel)

        panel.delegate = self
        panel.contentViewController = contentController
        contentController.onConfirmSelection = { [weak self] item in
            self?.onItemChosen?(item)
            self?.hidePanel()
        }
        contentController.onClearAll = { [weak self] in
            self?.onClearAll?()
        }
        contentController.onCancel = { [weak self] in
            self?.hidePanel()
        }
        panel.onCancelRequest = { [weak self] in
            self?.hidePanel()
        }
    }

    required init?(coder: NSCoder) {
        return nil
    }

    public func togglePanel() {
        if isPanelPresented {
            hidePanel()
        } else {
            showPanel()
        }
    }

    public func refreshAppearance(appearance: NSAppearance? = nil) {
        guard let panel = window else { return }
        let resolvedAppearance = appearance ?? SystemAppearanceResolver.currentAppearance()
        panel.appearance = resolvedAppearance
        panel.backgroundColor = .windowBackgroundColor
        contentController.refreshAppearance()
        panel.invalidateShadow()
        panel.displayIfNeeded()
    }

    public func showPanel() {
        guard let panel = window else { return }

        panel.alphaValue = 0
        refreshAppearance()

        let anchorPoint = anchorResolver.preferredAnchorPoint(fallbackMouseLocation: NSEvent.mouseLocation)
        let frame = positioner.frame(for: panelSize, near: anchorPoint)
        panel.setFrame(frame, display: false)

        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        refreshAppearance()
        panel.alphaValue = 1
        isPanelPresented = true
        contentController.prepareForPresentation()
    }

    public func hidePanel() {
        isPanelPresented = false
        window?.alphaValue = 0
        window?.orderOut(nil)
    }

    public func windowDidResignKey(_ notification: Notification) {
        hidePanel()
    }

    public func windowWillClose(_ notification: Notification) {
        isPanelPresented = false
    }
}

@MainActor
private final class ClipboardFloatingPanel: NSPanel {
    var onCancelRequest: (() -> Void)?

    override func cancelOperation(_ sender: Any?) {
        onCancelRequest?()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            onCancelRequest?()
            return
        }

        super.keyDown(with: event)
    }
}
