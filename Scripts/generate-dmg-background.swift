#!/usr/bin/swift

import AppKit
import Foundation

guard CommandLine.arguments.count == 3 else {
    fputs("Usage: generate-dmg-background.swift <output-png> <icon-path>\n", stderr)
    exit(1)
}

let outputPath = CommandLine.arguments[1]
let iconPath = CommandLine.arguments[2]
let canvasSize = NSSize(width: 720, height: 480)
let rect = NSRect(origin: .zero, size: canvasSize)

guard let iconImage = NSImage(contentsOfFile: iconPath) else {
    fputs("Unable to load icon image at \(iconPath)\n", stderr)
    exit(1)
}

guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(canvasSize.width),
    pixelsHigh: Int(canvasSize.height),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fputs("Unable to allocate bitmap context\n", stderr)
    exit(1)
}

bitmap.size = canvasSize

NSGraphicsContext.saveGraphicsState()
guard let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fputs("Unable to create graphics context\n", stderr)
    exit(1)
}

NSGraphicsContext.current = context

let backgroundGradient = NSGradient(colors: [
    NSColor(calibratedRed: 0.96, green: 0.98, blue: 1.0, alpha: 1.0),
    NSColor(calibratedRed: 0.90, green: 0.94, blue: 0.99, alpha: 1.0)
])!
backgroundGradient.draw(in: rect, angle: -90)

NSColor(calibratedRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.55).setFill()
NSBezierPath(roundedRect: rect.insetBy(dx: 28, dy: 28), xRadius: 28, yRadius: 28).fill()

func drawCircle(center: NSPoint, radius: CGFloat, fill: NSColor, stroke: NSColor? = nil) {
    let circleRect = NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    let path = NSBezierPath(ovalIn: circleRect)
    fill.setFill()
    path.fill()
    if let stroke {
        stroke.setStroke()
        path.lineWidth = 2
        path.stroke()
    }
}

let iconSpotY: CGFloat = 236
drawCircle(
    center: NSPoint(x: 180, y: iconSpotY),
    radius: 84,
    fill: NSColor.white.withAlphaComponent(0.78),
    stroke: NSColor(calibratedWhite: 1.0, alpha: 0.9)
)
drawCircle(
    center: NSPoint(x: 540, y: iconSpotY),
    radius: 84,
    fill: NSColor.white.withAlphaComponent(0.78),
    stroke: NSColor(calibratedWhite: 1.0, alpha: 0.9)
)

let iconRect = NSRect(x: 128, y: 184, width: 104, height: 104)
iconImage.draw(in: iconRect)

let arrowPath = NSBezierPath()
arrowPath.move(to: NSPoint(x: 288, y: 236))
arrowPath.line(to: NSPoint(x: 430, y: 236))
arrowPath.lineWidth = 14
arrowPath.lineCapStyle = .round
arrowPath.lineJoinStyle = .round
NSColor(calibratedRed: 0.22, green: 0.47, blue: 0.92, alpha: 0.85).setStroke()
arrowPath.stroke()

let arrowHead = NSBezierPath()
arrowHead.move(to: NSPoint(x: 430, y: 236))
arrowHead.line(to: NSPoint(x: 400, y: 260))
arrowHead.line(to: NSPoint(x: 400, y: 212))
arrowHead.close()
NSColor(calibratedRed: 0.22, green: 0.47, blue: 0.92, alpha: 0.85).setFill()
arrowHead.fill()

func centeredParagraphStyle() -> NSParagraphStyle {
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    return style
}

func draw(text: String, in frame: NSRect, font: NSFont, color: NSColor) {
    let attributes: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: centeredParagraphStyle()
    ]
    text.draw(in: frame, withAttributes: attributes)
}

draw(
    text: "Install Clipboard Panel",
    in: NSRect(x: 90, y: 382, width: 540, height: 34),
    font: .systemFont(ofSize: 30, weight: .bold),
    color: NSColor(calibratedRed: 0.14, green: 0.18, blue: 0.27, alpha: 1.0)
)
draw(
    text: "Drag the app into Applications to finish installation",
    in: NSRect(x: 96, y: 346, width: 528, height: 22),
    font: .systemFont(ofSize: 16, weight: .medium),
    color: NSColor(calibratedRed: 0.36, green: 0.43, blue: 0.55, alpha: 1.0)
)
draw(
    text: "Clipboard Panel",
    in: NSRect(x: 104, y: 114, width: 152, height: 22),
    font: .systemFont(ofSize: 17, weight: .semibold),
    color: NSColor(calibratedRed: 0.14, green: 0.18, blue: 0.27, alpha: 1.0)
)
draw(
    text: "Applications",
    in: NSRect(x: 462, y: 114, width: 156, height: 22),
    font: .systemFont(ofSize: 17, weight: .semibold),
    color: NSColor(calibratedRed: 0.14, green: 0.18, blue: 0.27, alpha: 1.0)
)

let noteRect = NSRect(x: 170, y: 56, width: 380, height: 18)
draw(
    text: "Built for macOS. No extra installer steps required.",
    in: noteRect,
    font: .systemFont(ofSize: 13, weight: .regular),
    color: NSColor(calibratedRed: 0.40, green: 0.46, blue: 0.56, alpha: 1.0)
)

NSGraphicsContext.restoreGraphicsState()

guard let pngData = bitmap.representation(using: .png, properties: [:]) else {
    fputs("Unable to encode PNG output\n", stderr)
    exit(1)
}

let outputURL = URL(fileURLWithPath: outputPath)
try FileManager.default.createDirectory(
    at: outputURL.deletingLastPathComponent(),
    withIntermediateDirectories: true
)
try pngData.write(to: outputURL)
