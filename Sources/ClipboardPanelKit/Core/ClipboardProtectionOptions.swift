import Foundation

public enum ClipboardStorageMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case persistent
    case memoryOnly

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .persistent:
            return "加密持久化"
        case .memoryOnly:
            return "仅内存保存"
        }
    }

    public var detail: String {
        switch self {
        case .persistent:
            return "历史使用本地加密文件保存，重启后仍可恢复。"
        case .memoryOnly:
            return "历史只保存在内存中，退出应用后自动清空。"
        }
    }
}

public enum ClipboardRetentionPolicy: String, Codable, CaseIterable, Identifiable, Sendable {
    case never
    case fifteenMinutes
    case oneHour
    case oneDay

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .never:
            return "不过期"
        case .fifteenMinutes:
            return "15 分钟后过期"
        case .oneHour:
            return "1 小时后过期"
        case .oneDay:
            return "24 小时后过期"
        }
    }

    public var interval: TimeInterval? {
        switch self {
        case .never:
            return nil
        case .fifteenMinutes:
            return 15 * 60
        case .oneHour:
            return 60 * 60
        case .oneDay:
            return 24 * 60 * 60
        }
    }
}
