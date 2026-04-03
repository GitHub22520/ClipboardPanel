import AppKit
import Foundation

@MainActor
public final class ClipboardMonitor: ClipboardMonitoring {
    private let pasteboard: NSPasteboard
    private let provider: ClipboardProviding
    private let historyStore: ClipboardHistoryStore
    private let settingsStore: AppSettingsStore
    private let sensitiveContentEvaluator: SensitiveContentEvaluator
    private let pollingInterval: TimeInterval

    private var timer: Timer?
    private var lastChangeCount: Int

    public init(
        pasteboard: NSPasteboard = .general,
        provider: ClipboardProviding,
        historyStore: ClipboardHistoryStore,
        settingsStore: AppSettingsStore,
        sensitiveContentEvaluator: SensitiveContentEvaluator = SensitiveContentEvaluator(),
        pollingInterval: TimeInterval = 0.4
    ) {
        self.pasteboard = pasteboard
        self.provider = provider
        self.historyStore = historyStore
        self.settingsStore = settingsStore
        self.sensitiveContentEvaluator = sensitiveContentEvaluator
        self.pollingInterval = pollingInterval
        self.lastChangeCount = pasteboard.changeCount
    }

    public func start() {
        stop()

        timer = Timer.scheduledTimer(
            withTimeInterval: pollingInterval,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.captureCurrentContentsIfNeeded()
            }
        }

        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }

    public func captureCurrentContentsIfNeeded() {
        historyStore.pruneExpiredItems()

        let currentChangeCount = pasteboard.changeCount
        guard currentChangeCount != lastChangeCount else { return }

        lastChangeCount = currentChangeCount

        guard let item = provider.captureCurrentItem(mode: settingsStore.captureMode) else { return }
        guard sensitiveContentEvaluator.shouldStore(item: item, filteringEnabled: settingsStore.filtersSensitiveText) else {
            return
        }
        historyStore.add(item)
        historyStore.updateLimit(settingsStore.maxHistoryItems)
    }
}
