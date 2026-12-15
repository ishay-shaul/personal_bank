import Foundation

enum ExpenseValidator {
    static let minPrice = Decimal(string: "0.01", locale: Locale(identifier: "en_US_POSIX"))!
    static let maxPrice = Decimal(1_000_000)
    static let maxNameLength = 100

    /// True when the price is finite and within [minPrice, maxPrice].
    static func isValidPrice(_ value: Decimal) -> Bool {
        value.isFinite && !value.isNaN && value >= minPrice && value <= maxPrice
    }

    /// True when the name fits within maxNameLength characters.
    static func isValidName(_ name: String) -> Bool {
        name.count <= maxNameLength
    }

    /// Parses user text into a decimal; nil when empty, non-numeric, non-finite or outside [0.01, 1000000].
    static func parsePrice(_ text: String) -> Decimal? {
        let s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return nil }
        // digits with at most one decimal point (mirrors the C++ checkPriceInput)
        var dots = 0
        for c in s {
            if c == "." { dots += 1 } else if !("0"..."9").contains(c) { return nil }
        }
        guard dots <= 1, s != ".", let value = Decimal(string: s, locale: Locale(identifier: "en_US_POSIX")) else { return nil }
        guard isValidPrice(value) else { return nil }
        return value
    }

    static func sanitizedName(_ text: String) -> String {
        String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxNameLength))
    }
}
