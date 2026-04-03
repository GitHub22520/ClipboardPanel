import Foundation

public enum ClipboardItemSearch {
    public static func filter(_ items: [ClipboardItem], query: String) -> [ClipboardItem] {
        let normalizedQuery = normalize(query)

        guard !normalizedQuery.isEmpty else {
            return items
        }

        return items.filter { item in
            searchableText(for: item).contains(normalizedQuery)
        }
    }

    private static func searchableText(for item: ClipboardItem) -> String {
        normalize([item.previewText, item.detailText].joined(separator: "\n"))
    }

    private static func normalize(_ value: String) -> String {
        value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
    }
}
