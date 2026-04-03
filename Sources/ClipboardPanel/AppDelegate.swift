import AppKit
import ClipboardPanelKit
import Combine
import Foundation

@MainActor
public final class AppDelegate: NSObject, NSApplicationDelegate {
    private var settingsStore: AppSettingsStore!
    private var historyStore: ClipboardHistoryStore!
    private var pasteboardService: PasteboardService!
    private var clipboardMonitor: ClipboardMonitor!
    private var hotKeyManager: GlobalHotKeyManager!
    private var panelController: ClipboardPanelController!
    private var settingsWindowController: SettingsWindowController!
    private var statusItemController: StatusItemController!
    private var singleInstanceController: SingleInstanceController!
    private let sensitiveContentEvaluator = SensitiveContentEvaluator()
    private var panelAnchorResolver: PanelAnchorResolver!
    private var cancellables = Set<AnyCancellable>()
    private var appearanceDidBecomeActiveObserver: NSObjectProtocol?
    private var appearanceThemeObserver: NSObjectProtocol?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        singleInstanceController = SingleInstanceController()
        guard singleInstanceController.acquireOrActivateExisting() else {
            NSApp.terminate(nil)
            return
        }

        settingsStore = AppSettingsStore()
        panelAnchorResolver = PanelAnchorResolver(settingsStore: settingsStore)
        historyStore = ClipboardHistoryStore(
            storageMode: settingsStore.storageMode,
            retentionPolicy: settingsStore.retentionPolicy,
            initialLimit: settingsStore.maxHistoryItems
        )
        pasteboardService = PasteboardService()
        clipboardMonitor = ClipboardMonitor(
            provider: pasteboardService,
            historyStore: historyStore,
            settingsStore: settingsStore,
            sensitiveContentEvaluator: sensitiveContentEvaluator
        )
        hotKeyManager = GlobalHotKeyManager(hotKey: settingsStore.hotKey)
        panelController = ClipboardPanelController(
            historyStore: historyStore,
            settingsStore: settingsStore,
            positioner: PanelPositioner(),
            anchorResolver: panelAnchorResolver
        )
        settingsWindowController = SettingsWindowController(
            settingsStore: settingsStore,
            anchorResolver: panelAnchorResolver,
            onClearHistory: { [weak self] in self?.historyStore.clear() }
        )
        statusItemController = StatusItemController()
        singleInstanceController.onActivationRequest = { [weak self] in
            self?.panelController.showPanel()
        }

        wireActions()
        bindSettings()
        bindAppearanceChanges()

        if
            let initialItem = pasteboardService.captureCurrentItem(mode: settingsStore.captureMode),
            sensitiveContentEvaluator.shouldStore(
                item: initialItem,
                filteringEnabled: settingsStore.filtersSensitiveText
            )
        {
            historyStore.add(initialItem)
        }

        clipboardMonitor.start()
        hotKeyManager.start()
    }

    public func applicationWillTerminate(_ notification: Notification) {
        hotKeyManager.stop()
        clipboardMonitor.stop()
        singleInstanceController.stop()

        if let appearanceDidBecomeActiveObserver {
            NotificationCenter.default.removeObserver(appearanceDidBecomeActiveObserver)
        }

        if let appearanceThemeObserver {
            DistributedNotificationCenter.default().removeObserver(appearanceThemeObserver)
        }
    }

    private func wireActions() {
        hotKeyManager.onHotKeyPressed = { [weak self] in
            self?.panelController.togglePanel()
        }

        hotKeyManager.onRegistrationFallback = { [weak self] fallback in
            self?.settingsStore.hotKey = fallback
        }

        panelController.onItemChosen = { [weak self] item in
            self?.pasteboardService.write(item)
        }

        panelController.onClearAll = { [weak self] in
            self?.historyStore.clear()
        }

        statusItemController.onShowPanel = { [weak self] in
            self?.panelController.showPanel()
        }

        statusItemController.onOpenSettings = { [weak self] in
            self?.settingsWindowController.present()
        }

        statusItemController.onQuit = {
            NSApp.terminate(nil)
        }
    }

    private func bindSettings() {
        settingsStore.$maxHistoryItems
            .removeDuplicates()
            .sink { [weak self] limit in
                self?.historyStore.updateLimit(limit)
            }
            .store(in: &cancellables)

        settingsStore.$storageMode
            .removeDuplicates()
            .sink { [weak self] mode in
                self?.historyStore.updateStorageMode(mode)
            }
            .store(in: &cancellables)

        settingsStore.$retentionPolicy
            .removeDuplicates()
            .sink { [weak self] policy in
                self?.historyStore.updateRetentionPolicy(policy)
            }
            .store(in: &cancellables)

        settingsStore.$hotKey
            .removeDuplicates()
            .sink { [weak self] hotKey in
                self?.hotKeyManager.update(hotKey: hotKey)
            }
            .store(in: &cancellables)
    }

    private func bindAppearanceChanges() {
        appearanceDidBecomeActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: NSApp,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshAppearance()
            }
        }

        appearanceThemeObserver = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshAppearance()
            }
        }
    }

    private func refreshAppearance() {
        let appearance = SystemAppearanceResolver.currentAppearance()
        NSApp.appearance = appearance
        panelController?.refreshAppearance(appearance: appearance)
        settingsWindowController?.refreshAppearance(appearance: appearance)
    }
}
