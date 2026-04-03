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

    public var hotKeyDisplayString: String {
        hotKey.displayString
    }

    private let defaults: UserDefaults
    private let maxItemsKey = "settings.maxHistoryItems"
    private let captureModeKey = "settings.captureMode"
    private let hotKeyKey = "settings.hotKey"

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
    }

    public func reset() {
        maxHistoryItems = 10
        captureMode = .plainText
        hotKey = .default
    }

    private func persist() {
        defaults.set(maxHistoryItems, forKey: maxItemsKey)
        defaults.set(captureMode.rawValue, forKey: captureModeKey)
        defaults.set(try? JSONEncoder().encode(hotKey), forKey: hotKeyKey)
    }

    private static func clamp(_ value: Int) -> Int {
        min(max(value, minimumHistoryCount), maximumHistoryCount)
    }
}
