import AppKit
import Foundation

@MainActor
public final class ClipboardMonitor: ClipboardMonitoring {
    private let pasteboard: NSPasteboard
    private let provider: ClipboardProviding
    private let historyStore: ClipboardHistoryStore
    private let settingsStore: AppSettingsStore
    private let sensitiveContentEvaluator: SensitiveContentEvaluator
    private let activePollingInterval: TimeInterval
    private let idlePollingInterval: TimeInterval
    private let idleTransitionThreshold: Int

    private var timer: Timer?
    private var lastChangeCount: Int
    private var currentPollingInterval: TimeInterval
    private var consecutiveIdlePolls = 0

    public init(
        pasteboard: NSPasteboard = .general,
        provider: ClipboardProviding,
        historyStore: ClipboardHistoryStore,
        settingsStore: AppSettingsStore,
        sensitiveContentEvaluator: SensitiveContentEvaluator = SensitiveContentEvaluator(),
        activePollingInterval: TimeInterval = 0.35,
        idlePollingInterval: TimeInterval = 1.2,
        idleTransitionThreshold: Int = 5
    ) {
        self.pasteboard = pasteboard
        self.provider = provider
        self.historyStore = historyStore
        self.settingsStore = settingsStore
        self.sensitiveContentEvaluator = sensitiveContentEvaluator
        self.activePollingInterval = activePollingInterval
        self.idlePollingInterval = idlePollingInterval
        self.idleTransitionThreshold = idleTransitionThreshold
        self.lastChangeCount = pasteboard.changeCount
        self.currentPollingInterval = activePollingInterval
    }

    public func start() {
        consecutiveIdlePolls = 0
        currentPollingInterval = activePollingInterval
        scheduleTimer(interval: currentPollingInterval)
    }

    private func scheduleTimer(interval: TimeInterval) {
        stop()

        timer = Timer.scheduledTimer(
            withTimeInterval: interval,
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

        guard currentChangeCount != lastChangeCount else {
            consecutiveIdlePolls += 1

            if consecutiveIdlePolls >= idleTransitionThreshold,
               currentPollingInterval != idlePollingInterval
            {
                currentPollingInterval = idlePollingInterval
                scheduleTimer(interval: idlePollingInterval)
            }

            return
        }

        lastChangeCount = currentChangeCount
        consecutiveIdlePolls = 0

        if currentPollingInterval != activePollingInterval {
            currentPollingInterval = activePollingInterval
            scheduleTimer(interval: activePollingInterval)
        }

        guard let item = provider.captureCurrentItem(mode: settingsStore.captureMode) else { return }
        guard sensitiveContentEvaluator.shouldStore(item: item, filteringEnabled: settingsStore.filtersSensitiveText) else {
            return
        }
        historyStore.add(item)
        historyStore.updateLimit(settingsStore.maxHistoryItems)
    }
}
