import AppKit
import ApplicationServices
import Foundation

public protocol TextInsertionLocating {
    var isAccessibilityTrusted: Bool { get }
    func currentInsertionPoint() -> NSPoint?
}

public struct AccessibilityTextInsertionLocator: TextInsertionLocating {
    public init() {}

    public var isAccessibilityTrusted: Bool {
        AXIsProcessTrusted()
    }

    public func currentInsertionPoint() -> NSPoint? {
        guard isAccessibilityTrusted else { return nil }

        let systemWideElement = AXUIElementCreateSystemWide()

        var focusedElementRef: CFTypeRef?
        let focusStatus = AXUIElementCopyAttributeValue(
            systemWideElement,
            kAXFocusedUIElementAttribute as CFString,
            &focusedElementRef
        )

        guard focusStatus == .success, let focusedElementRef else { return nil }
        let focusedElement = focusedElementRef as! AXUIElement

        var selectedRangeRef: CFTypeRef?
        let rangeStatus = AXUIElementCopyAttributeValue(
            focusedElement,
            kAXSelectedTextRangeAttribute as CFString,
            &selectedRangeRef
        )

        guard rangeStatus == .success, let selectedRangeRef else {
            return nil
        }
        let selectedRangeValue = selectedRangeRef as! AXValue

        var boundsRef: CFTypeRef?
        let boundsStatus = AXUIElementCopyParameterizedAttributeValue(
            focusedElement,
            kAXBoundsForRangeParameterizedAttribute as CFString,
            selectedRangeValue,
            &boundsRef
        )

        guard boundsStatus == .success, let boundsRef else {
            return nil
        }
        let boundsValue = boundsRef as! AXValue

        var rect = CGRect.zero
        guard AXValueGetValue(boundsValue, .cgRect, &rect), !rect.isNull, !rect.isEmpty else {
            return nil
        }

        return NSPoint(x: rect.minX, y: rect.maxY)
    }
}

@MainActor
public final class PanelAnchorResolver: PanelAnchorResolving {
    private let settingsStore: AppSettingsStore
    private let textInsertionLocator: TextInsertionLocating

    public init(
        settingsStore: AppSettingsStore,
        textInsertionLocator: TextInsertionLocating = AccessibilityTextInsertionLocator()
    ) {
        self.settingsStore = settingsStore
        self.textInsertionLocator = textInsertionLocator
    }

    public var canReadTextInsertionPoint: Bool {
        textInsertionLocator.isAccessibilityTrusted
    }

    public func preferredAnchorPoint(fallbackMouseLocation: NSPoint) -> NSPoint {
        switch settingsStore.panelAnchorMode {
        case .mousePointer:
            return fallbackMouseLocation
        case .textInsertionPoint:
            return textInsertionLocator.currentInsertionPoint() ?? fallbackMouseLocation
        }
    }
}
