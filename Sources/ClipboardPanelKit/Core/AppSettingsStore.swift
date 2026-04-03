import Combine
import Foundation

@MainActor
public final class AppSettingsStore: ObservableObject {
    public static let minimumHistoryCount = 5
    public static let maximumHistoryCount = 50

    @Published public var maxHistoryItems: Int {
        didSet {
            let clampedValue = Self.clamp(maxHistoryItems)

            guard clampedValue == maxHistoryItems else {
                maxHistoryItems = clampedValue
                return
            }

            persist()
        }
    }

    @Published public var captureMode: ClipboardCaptureMode {
        didSet { persist() }
    }

    @Published public var hotKey: HotKeyConfiguration {
        didSet { persist() }
    }

    @Published public var storageMode: ClipboardStorageMode {
        didSet { persist() }
    }

    @Published public var retentionPolicy: ClipboardRetentionPolicy {
        didSet { persist() }
    }

    @Published public var filtersSensitiveText: Bool {
        didSet { persist() }
    }

    @Published public var panelAnchorMode: PanelPresentationAnchorMode {
        didSet { persist() }
    }

    @Published public var showsHoverPreview: Bool {
        didSet { persist() }
    }

    public var hotKeyDisplayString: String {
        hotKey.displayString
    }

    private let defaults: UserDefaults
    private let maxItemsKey = "settings.maxHistoryItems"
    private let captureModeKey = "settings.captureMode"
    private let hotKeyKey = "settings.hotKey"
    private let storageModeKey = "settings.storageMode"
    private let retentionPolicyKey = "settings.retentionPolicy"
    private let filtersSensitiveTextKey = "settings.filtersSensitiveText"
    private let panelAnchorModeKey = "settings.panelAnchorMode"
    private let showsHoverPreviewKey = "settings.showsHoverPreview"

    public init(
        defaults: UserDefaults = .standard
    ) {
        self.defaults = defaults

        let storedCount = defaults.object(forKey: maxItemsKey) as? Int ?? 10
        self.maxHistoryItems = Self.clamp(storedCount)

        if
            let rawValue = defaults.string(forKey: captureModeKey),
            let mode = ClipboardCaptureMode(rawValue: rawValue)
        {
            self.captureMode = mode
        } else {
            self.captureMode = .plainText
        }

        if
            let data = defaults.data(forKey: hotKeyKey),
            let hotKey = try? JSONDecoder().decode(HotKeyConfiguration.self, from: data)
        {
            self.hotKey = hotKey
        } else {
            self.hotKey = .default
        }

        if
            let rawValue = defaults.string(forKey: storageModeKey),
            let storageMode = ClipboardStorageMode(rawValue: rawValue)
        {
            self.storageMode = storageMode
        } else {
            self.storageMode = .persistent
        }

        if
            let rawValue = defaults.string(forKey: retentionPolicyKey),
            let retentionPolicy = ClipboardRetentionPolicy(rawValue: rawValue)
        {
            self.retentionPolicy = retentionPolicy
        } else {
            self.retentionPolicy = .never
        }

        if defaults.object(forKey: filtersSensitiveTextKey) != nil {
            self.filtersSensitiveText = defaults.bool(forKey: filtersSensitiveTextKey)
        } else {
            self.filtersSensitiveText = true
        }

        if
            let rawValue = defaults.string(forKey: panelAnchorModeKey),
            let panelAnchorMode = PanelPresentationAnchorMode(rawValue: rawValue)
        {
            self.panelAnchorMode = panelAnchorMode
        } else {
            self.panelAnchorMode = .mousePointer
        }

        if defaults.object(forKey: showsHoverPreviewKey) != nil {
            self.showsHoverPreview = defaults.bool(forKey: showsHoverPreviewKey)
        } else {
            self.showsHoverPreview = true
        }
    }

    public func reset() {
        maxHistoryItems = 10
        captureMode = .plainText
        hotKey = .default
        storageMode = .persistent
        retentionPolicy = .never
        filtersSensitiveText = true
        panelAnchorMode = .mousePointer
        showsHoverPreview = true
    }

    private func persist() {
        defaults.set(maxHistoryItems, forKey: maxItemsKey)
        defaults.set(captureMode.rawValue, forKey: captureModeKey)
        defaults.set(try? JSONEncoder().encode(hotKey), forKey: hotKeyKey)
        defaults.set(storageMode.rawValue, forKey: storageModeKey)
        defaults.set(retentionPolicy.rawValue, forKey: retentionPolicyKey)
        defaults.set(filtersSensitiveText, forKey: filtersSensitiveTextKey)
        defaults.set(panelAnchorMode.rawValue, forKey: panelAnchorModeKey)
        defaults.set(showsHoverPreview, forKey: showsHoverPreviewKey)
    }

    private static func clamp(_ value: Int) -> Int {
        min(max(value, minimumHistoryCount), maximumHistoryCount)
    }
}
