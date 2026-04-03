import AppKit
import Foundation
import UniformTypeIdentifiers

@MainActor
public final class PasteboardService: ClipboardProviding {
    public static let supportedTypes: [NSPasteboard.PasteboardType] = [
        .string,
        .rtf,
        .rtfd,
        .html,
        .pdf,
        .png,
        .tiff,
        .URL,
        .fileURL
    ]

    private let pasteboard: NSPasteboard
    private let maximumPayloadBytes: Int

    public init(
        pasteboard: NSPasteboard = .general,
        maximumPayloadBytes: Int = 8 * 1024 * 1024
    ) {
        self.pasteboard = pasteboard
        self.maximumPayloadBytes = maximumPayloadBytes
    }

    public func captureCurrentItem(mode: ClipboardCaptureMode) -> ClipboardItem? {
        guard let pasteboardItem = pasteboard.pasteboardItems?.first else { return nil }

        let payloads: [ClipboardPayload]
        switch mode {
        case .plainText:
            payloads = capturePlainText(from: pasteboardItem)
        case .richText:
            payloads = captureRichPayloads(from: pasteboardItem)
        }

        guard !payloads.isEmpty else { return nil }

        return ClipboardItem(
            previewText: makePreviewText(from: payloads),
            payloads: payloads
        )
    }

    public func write(_ item: ClipboardItem) {
        let outputItem = NSPasteboardItem()

        for payload in item.payloads {
            let type = NSPasteboard.PasteboardType(payload.typeIdentifier)

            switch payload.storageKind {
            case .utf8String:
                guard let string = String(data: payload.data, encoding: .utf8) else { continue }
                outputItem.setString(string, forType: type)
            case .rawData:
                outputItem.setData(payload.data, forType: type)
            }
        }

        pasteboard.clearContents()
        pasteboard.writeObjects([outputItem])
    }

    private func capturePlainText(from pasteboardItem: NSPasteboardItem) -> [ClipboardPayload] {
        guard let string = pasteboardItem.string(forType: .string) else { return [] }
        return [
            ClipboardPayload(
                typeIdentifier: NSPasteboard.PasteboardType.string.rawValue,
                storageKind: .utf8String,
                data: Data(string.utf8)
            )
        ]
    }

    private func captureRichPayloads(from pasteboardItem: NSPasteboardItem) -> [ClipboardPayload] {
        var totalBytes = 0
        var payloads: [ClipboardPayload] = []

        for type in Self.supportedTypes where pasteboardItem.types.contains(type) {
            if let string = pasteboardItem.string(forType: type) {
                let data = Data(string.utf8)
                guard totalBytes + data.count <= maximumPayloadBytes else { continue }

                payloads.append(
                    ClipboardPayload(
                        typeIdentifier: type.rawValue,
                        storageKind: .utf8String,
                        data: data
                    )
                )
                totalBytes += data.count
                continue
            }

            if let data = pasteboardItem.data(forType: type) {
                guard totalBytes + data.count <= maximumPayloadBytes else { continue }

                payloads.append(
                    ClipboardPayload(
                        typeIdentifier: type.rawValue,
                        storageKind: .rawData,
                        data: data
                    )
                )
                totalBytes += data.count
            }
        }

        if payloads.isEmpty {
            return capturePlainText(from: pasteboardItem)
        }

        return payloads
    }

    private func makePreviewText(from payloads: [ClipboardPayload]) -> String {
        if let stringPayload = payloads.first(where: { $0.storageKind == .utf8String }),
           let string = String(data: stringPayload.data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !string.isEmpty
        {
            return string.replacingOccurrences(of: "\n", with: " ")
        }

        let typeIdentifiers = Set(payloads.map(\.typeIdentifier))

        if typeIdentifiers.contains(UTType.png.identifier) || typeIdentifiers.contains(UTType.tiff.identifier) {
            return "图片内容"
        }

        if typeIdentifiers.contains(NSPasteboard.PasteboardType.fileURL.rawValue) {
            return "文件或文件夹"
        }

        if typeIdentifiers.contains(NSPasteboard.PasteboardType.html.rawValue) || typeIdentifiers.contains(NSPasteboard.PasteboardType.rtf.rawValue) {
            return "富文本内容"
        }

        return "未知剪切板内容"
    }
}
