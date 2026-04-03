import CryptoKit
import Foundation

public enum ClipboardCaptureMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case plainText
    case richText

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .plainText:
            return "仅纯文本保存"
        case .richText:
            return "尽量保留原格式保存"
        }
    }

    public var detail: String {
        switch self {
        case .plainText:
            return "只保存 UTF-8 文本，内存占用最低，最稳妥。"
        case .richText:
            return "尽量保留富文本、HTML、图片等常见格式，超大内容会自动降级。"
        }
    }
}

public enum ClipboardPayloadStorageKind: String, Codable, Hashable, Sendable {
    case utf8String
    case rawData
}

public struct ClipboardPayload: Codable, Hashable, Sendable {
    public let typeIdentifier: String
    public let storageKind: ClipboardPayloadStorageKind
    public let data: Data

    public init(typeIdentifier: String, storageKind: ClipboardPayloadStorageKind, data: Data) {
        self.typeIdentifier = typeIdentifier
        self.storageKind = storageKind
        self.data = data
    }
}

public struct ClipboardItem: Codable, Hashable, Identifiable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let previewText: String
    public let payloads: [ClipboardPayload]
    public let signature: String

    public init(
        id: UUID = UUID(),
        createdAt: Date = Date(),
        previewText: String,
        payloads: [ClipboardPayload]
    ) {
        self.id = id
        self.createdAt = createdAt
        self.previewText = previewText
        self.payloads = payloads
        self.signature = Self.makeSignature(for: payloads)
    }

    public var detailText: String {
        let types = payloads.map(\.typeIdentifier).joined(separator: ", ")
        return types.isEmpty ? "无可识别类型" : types
    }

    private static func makeSignature(for payloads: [ClipboardPayload]) -> String {
        var hasher = SHA256()

        for payload in payloads {
            hasher.update(data: Data(payload.typeIdentifier.utf8))
            hasher.update(data: Data([0x00]))
            hasher.update(data: Data(payload.storageKind.rawValue.utf8))
            hasher.update(data: Data([0x00]))
            hasher.update(data: payload.data)
            hasher.update(data: Data([0xFF]))
        }

        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
