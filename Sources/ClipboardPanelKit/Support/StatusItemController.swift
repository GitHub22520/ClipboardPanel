import AppKit
import Foundation

@MainActor
public final class StatusItemController: NSObject {
    public var onShowPanel: (() -> Void)?
    public var onOpenSettings: (() -> Void)?
    public var onQuit: (() -> Void)?

    private let statusItem: NSStatusItem

    public override init() {
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()
        configure()
    }

    private func configure() {
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "clipboard", accessibilityDescription: "Clipboard Panel")
            button.toolTip = "Clipboard Panel"
        }

        let menu = NSMenu()
        menu.addItem(
            withTitle: "显示剪切板面板",
            action: #selector(handleTogglePanel),
            keyEquivalent: ""
        )
        menu.addItem(
            withTitle: "设置…",
            action: #selector(handleOpenSettings),
            keyEquivalent: ","
        )
        menu.addItem(.separator())
        menu.addItem(
            withTitle: "退出 Clipboard Panel",
            action: #selector(handleQuit),
            keyEquivalent: "q"
        )

        menu.items.forEach { $0.target = self }
        statusItem.menu = menu
    }

    @objc private func handleTogglePanel() {
        onShowPanel?()
    }

    @objc private func handleOpenSettings() {
        onOpenSettings?()
    }

    @objc private func handleQuit() {
        onQuit?()
    }
}
