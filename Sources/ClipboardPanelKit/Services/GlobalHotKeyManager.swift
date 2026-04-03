import Carbon
import Foundation

@MainActor
public final class GlobalHotKeyManager: GlobalHotKeyManaging {
    public var onHotKeyPressed: (() -> Void)?
    public var onRegistrationFallback: ((HotKeyConfiguration) -> Void)?

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?

    private let hotKeyID: EventHotKeyID
    private var currentHotKey: HotKeyConfiguration
    private var registeredHotKey: HotKeyConfiguration?

    public init(
        hotKey: HotKeyConfiguration = .default
    ) {
        self.currentHotKey = hotKey
        self.hotKeyID = EventHotKeyID(signature: OSType(0x434C4950), id: 1)
    }

    public func start() {
        stop()

        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, eventRef, userData in
                guard let userData else { return noErr }

                let manager = Unmanaged<GlobalHotKeyManager>.fromOpaque(userData).takeUnretainedValue()
                var hotKeyID = EventHotKeyID()
                let dataSize = MemoryLayout<EventHotKeyID>.size

                let result = GetEventParameter(
                    eventRef,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    dataSize,
                    nil,
                    &hotKeyID
                )

                guard result == noErr, hotKeyID.id == manager.hotKeyID.id else { return noErr }

                DispatchQueue.main.async {
                    manager.onHotKeyPressed?()
                }

                return noErr
            },
            1,
            &eventSpec,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerRef
        )

        guard status == noErr else { return }

        register(hotKey: currentHotKey)
    }

    public func update(hotKey: HotKeyConfiguration) {
        currentHotKey = hotKey

        guard eventHandlerRef != nil else { return }
        register(hotKey: hotKey)
    }

    private func register(hotKey: HotKeyConfiguration) {
        let previous = registeredHotKey
        unregisterHotKey()

        let status = RegisterEventHotKey(
            hotKey.keyCode,
            hotKey.carbonModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        guard status == noErr else {
            if let previous {
                _ = RegisterEventHotKey(
                    previous.keyCode,
                    previous.carbonModifiers,
                    hotKeyID,
                    GetApplicationEventTarget(),
                    0,
                    &hotKeyRef
                )
                registeredHotKey = previous
                currentHotKey = previous
                onRegistrationFallback?(previous)
            }
            return
        }

        registeredHotKey = hotKey
    }

    public func stop() {
        unregisterHotKey()

        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
    }

    private func unregisterHotKey() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
    }
}
