import Foundation
import SwiftData

/// Pure logic behind the month dashboard (total + pie-chart slices), kept separate from the views so it can be tested.
struct MonthSummary {
    let total: Decimal
    let slices: [CategorySlice]

    init(expenses: [Expense]) {
        let total = expenses.reduce(Decimal.zero) { $0 + $1.price }
        self.total = total
        guard total > 0 else { slices = []; return }
        slices = ExpenseType.allCases.compactMap { type in
            let sum = expenses.filter { $0.type == type }.reduce(Decimal.zero) { $0 + $1.price }
            guard sum > 0 else { return nil }
            return CategorySlice(type: type, amount: sum, fraction: (sum / total).doubleValue)
        }
    }

    /// Same filter the dashboard's @Query uses: expenses dated within [monthStart, next month).
    static func predicate(for monthStart: Date) -> Predicate<Expense> {
        let end = MonthHelper.endOfMonth(monthStart)
        return #Predicate<Expense> { $0.date >= monthStart && $0.date < end }
    }
}
