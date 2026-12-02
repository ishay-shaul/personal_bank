import Foundation

enum ExpenseValidator {
    static let maxPrice = Decimal(1_000_000_000)
    static let maxNameLength = 100

    /// Parses user text into a positive decimal; nil when empty, non-numeric, <= 0 or absurdly large.
    static func parsePrice(_ text: String) -> Decimal? {
        let s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return nil }
        // digits with at most one decimal point (mirrors the C++ checkPriceInput)
        var dots = 0
        for c in s {
            if c == "." { dots += 1 } else if !("0"..."9").contains(c) { return nil }
        }
        guard dots <= 1, s != ".", let value = Decimal(string: s, locale: Locale(identifier: "en_US_POSIX")) else { return nil }
        guard value > 0, value < maxPrice else { return nil }
        return value
    }

    static func sanitizedName(_ text: String) -> String {
        String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxNameLength))
    }
}
