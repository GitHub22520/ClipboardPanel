import Foundation

public struct SensitiveContentEvaluator {
    public init() {}

    public func shouldStore(item: ClipboardItem, filteringEnabled: Bool) -> Bool {
        guard filteringEnabled else { return true }

        for payload in item.payloads where payload.storageKind == .utf8String {
            guard let text = String(data: payload.data, encoding: .utf8) else { continue }
            if isSensitive(text: text) {
                return false
            }
        }

        return true
    }

    public func isSensitive(text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        if trimmed.contains("BEGIN PRIVATE KEY") || trimmed.contains("BEGIN RSA PRIVATE KEY") {
            return true
        }

        let patterns = [
            #"AKIA[0-9A-Z]{16}"#,
            #"gh[pousr]_[A-Za-z0-9_]{20,}"#,
            #"sk_(live|test)_[A-Za-z0-9]{16,}"#,
            #"[A-Za-z0-9_-]{12,}\.[A-Za-z0-9_-]{12,}\.[A-Za-z0-9_-]{12,}"#,
            #"(?i)(token|secret|password|passwd|api[_-]?key|access[_-]?key)\s*[:=]\s*\S{8,}"#
        ]

        for pattern in patterns {
            if trimmed.range(of: pattern, options: .regularExpression) != nil {
                return true
            }
        }

        return false
    }
}
