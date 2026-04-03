import Foundation

public enum PanelPresentationAnchorMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case mousePointer
    case textInsertionPoint

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .mousePointer:
            return "鼠标指向位置"
        case .textInsertionPoint:
            return "当前输入光标位置"
        }
    }

    public var detail: String {
        switch self {
        case .mousePointer:
            return "始终在当前鼠标附近弹出，最稳定。"
        case .textInsertionPoint:
            return "优先跟随文本输入插入点弹出；取不到时自动回退到鼠标位置。"
        }
    }
}
