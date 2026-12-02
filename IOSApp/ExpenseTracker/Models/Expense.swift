import Foundation
import SwiftData

@Model
final class Expense {
    var id: UUID = UUID()
    var date: Date = Date.now
    var name: String = ""
    var price: Decimal = 0
    var type: ExpenseType = ExpenseType.other

    init?(id: UUID = UUID(), date: Date = .now, name: String = "", price: Decimal, type: ExpenseType = .other) {
        // Model-layer guard: price must be strictly positive (Decimal, never Double).
        guard price > 0 else { return nil }
        self.id = id
        self.date = date
        self.name = name
        self.price = price
        self.type = type
    }

    var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Unnamed" : trimmed
    }
}
