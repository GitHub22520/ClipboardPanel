import AppKit
import Foundation

public struct PanelPositioner: PanelPositioning {
    private let screenProvider: () -> [NSScreen]
    private let margin: CGFloat
    private let cursorOffset: NSPoint

    public init(
        screenProvider: @escaping () -> [NSScreen] = { NSScreen.screens },
        margin: CGFloat = 12,
        cursorOffset: NSPoint = NSPoint(x: 16, y: -16)
    ) {
        self.screenProvider = screenProvider
        self.margin = margin
        self.cursorOffset = cursorOffset
    }

    public func frame(for panelSize: NSSize, near mouseLocation: NSPoint) -> NSRect {
        let screenFrame = screenFrame(containing: mouseLocation) ?? NSScreen.main?.visibleFrame ?? .zero
        return frame(for: panelSize, near: mouseLocation, within: screenFrame)
    }

    public func frame(for panelSize: NSSize, near mouseLocation: NSPoint, within screenFrame: NSRect) -> NSRect {
        var origin = NSPoint(
            x: mouseLocation.x + cursorOffset.x,
            y: mouseLocation.y + cursorOffset.y - panelSize.height
        )

        if origin.x + panelSize.width > screenFrame.maxX - margin {
            origin.x = screenFrame.maxX - panelSize.width - margin
        }

        if origin.y < screenFrame.minY + margin {
            origin.y = mouseLocation.y + abs(cursorOffset.y)
        }

        origin.x = max(screenFrame.minX + margin, origin.x)
        origin.y = min(origin.y, screenFrame.maxY - panelSize.height - margin)
        origin.y = max(screenFrame.minY + margin, origin.y)

        return NSRect(origin: origin, size: panelSize)
    }

    private func screenFrame(containing point: NSPoint) -> NSRect? {
        screenProvider()
            .map(\.visibleFrame)
            .first(where: { $0.contains(point) })
    }
}
