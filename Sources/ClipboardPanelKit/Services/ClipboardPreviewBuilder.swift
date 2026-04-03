import AppKit
import Foundation
import UniformTypeIdentifiers

public enum ClipboardPreviewContent {
    case plainText(String)
    case attributedText(NSAttributedString)
    case image(NSImage)
    case summary(String)
}

public struct ClipboardPreviewBuilder {
    public init() {}

    public func makePreviewContent(for item: ClipboardItem) -> ClipboardPreviewContent {
        if let attributedText = attributedTextContent(for: item) {
            return .attributedText(attributedText)
        }

        if let plainText = plainTextContent(for: item) {
            return .plainText(plainText)
        }

        if let image = imageContent(for: item) {
            return .image(image)
        }

        if let fileSummary = fileSummary(for: item) {
            return .summary(fileSummary)
        }

        if item.payloads.contains(where: { $0.typeIdentifier == NSPasteboard.PasteboardType.pdf.rawValue }) {
            return .summary("这是 PDF 内容。当前 MVP 版本暂不展开 PDF 预览，但仍可正常恢复到系统剪切板。")
        }

        return .summary("当前内容类型暂不支持展开预览，但可以继续选择并恢复到系统剪切板。")
    }

    private func plainTextContent(for item: ClipboardItem) -> String? {
        let preferredTypes = [
            NSPasteboard.PasteboardType.string.rawValue,
            NSPasteboard.PasteboardType.html.rawValue,
            UTType.plainText.identifier,
            UTType.utf8PlainText.identifier
        ]

        for typeIdentifier in preferredTypes {
            if let payload = item.payloads.first(where: { $0.typeIdentifier == typeIdentifier }),
               let string = string(from: payload),
               !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return string
            }
        }

        for payload in item.payloads where payload.storageKind == .utf8String {
            if let string = string(from: payload),
               !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return string
            }
        }

        return nil
    }

    private func attributedTextContent(for item: ClipboardItem) -> NSAttributedString? {
        let preferredTypes = [
            NSPasteboard.PasteboardType.rtf.rawValue,
            NSPasteboard.PasteboardType.rtfd.rawValue,
            NSPasteboard.PasteboardType.html.rawValue
        ]

        for typeIdentifier in preferredTypes {
            guard let payload = item.payloads.first(where: { $0.typeIdentifier == typeIdentifier }) else {
                continue
            }

            let data = payload.data

            if typeIdentifier == NSPasteboard.PasteboardType.html.rawValue {
                if let attributed = try? NSAttributedString(
                    data: data,
                    options: [
                        .documentType: NSAttributedString.DocumentType.html,
                        .characterEncoding: String.Encoding.utf8.rawValue
                    ],
                    documentAttributes: nil
                ), attributed.length > 0 {
                    return attributed
                }
                continue
            }

            if let attributed = try? NSAttributedString(
                data: data,
                options: [.documentType: NSAttributedString.DocumentType.rtf],
                documentAttributes: nil
            ), attributed.length > 0 {
                return attributed
            }
        }

        return nil
    }

    private func imageContent(for item: ClipboardItem) -> NSImage? {
        let imageTypes = [
            UTType.png.identifier,
            UTType.tiff.identifier
        ]

        for typeIdentifier in imageTypes {
            guard let payload = item.payloads.first(where: { $0.typeIdentifier == typeIdentifier }) else {
                continue
            }

            if let image = NSImage(data: payload.data) {
                return image
            }
        }

        return nil
    }

    private func fileSummary(for item: ClipboardItem) -> String? {
        guard let payload = item.payloads.first(where: { $0.typeIdentifier == NSPasteboard.PasteboardType.fileURL.rawValue }),
              let rawValue = string(from: payload) else {
            return nil
        }

        let lines = rawValue
            .split(whereSeparator: \.isNewline)
            .prefix(8)
            .map { URL(string: String($0))?.lastPathComponent ?? String($0) }

        guard !lines.isEmpty else { return nil }
        return lines.joined(separator: "\n")
    }

    private func string(from payload: ClipboardPayload) -> String? {
        switch payload.storageKind {
        case .utf8String:
            return String(data: payload.data, encoding: .utf8)
        case .rawData:
            return String(data: payload.data, encoding: .utf8)
        }
    }
}
