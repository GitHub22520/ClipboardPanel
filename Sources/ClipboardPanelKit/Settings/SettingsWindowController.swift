import AppKit
import SwiftUI

@MainActor
public final class SettingsWindowController: NSWindowController {
    public init(
        settingsStore: AppSettingsStore,
        anchorResolver: PanelAnchorResolving,
        onClearHistory: @escaping () -> Void
    ) {
        let rootView = SettingsView(
            settingsStore: settingsStore,
            anchorResolver: anchorResolver,
            onClearHistory: {}
        )
        let contentController = NSHostingController(rootView: rootView)

        let window = NSWindow(contentViewController: contentController)
        window.title = "Clipboard Panel 设置"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.setContentSize(NSSize(width: 620, height: 460))
        window.contentMinSize = NSSize(width: 620, height: 460)
        window.isReleasedWhenClosed = false
        window.center()

        super.init(window: window)

        contentController.rootView = SettingsView(
            settingsStore: settingsStore,
            anchorResolver: anchorResolver,
            onClearHistory: { [weak self] in
                self?.confirmClearHistory(onConfirm: onClearHistory)
            }
        )
    }

    required init?(coder: NSCoder) {
        return nil
    }

    public func present() {
        refreshAppearance()
        window?.center()
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    public func refreshAppearance(appearance: NSAppearance? = nil) {
        let resolvedAppearance = appearance ?? SystemAppearanceResolver.currentAppearance()
        window?.appearance = resolvedAppearance
        window?.backgroundColor = .windowBackgroundColor
        window?.invalidateShadow()
        window?.displayIfNeeded()
    }

    private func confirmClearHistory(onConfirm: @escaping () -> Void) {
        guard window != nil else {
            onConfirm()
            return
        }

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "清空所有剪切历史？"
        alert.informativeText = "这个操作无法撤销。"
        alert.addButton(withTitle: "清空")
        alert.addButton(withTitle: "取消")

        let response = alert.runModal()
        if response == .alertFirstButtonReturn {
            onConfirm()
        }
    }
}
