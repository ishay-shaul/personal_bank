import Foundation

/// Day filtering and sorting for the purchases list (independent of each other).
enum ExpenseListFilter {
    /// Distinct start-of-day dates that have expenses, newest first.
    static func days(in expenses: [Expense], calendar: Calendar = .current) -> [Date] {
        Array(Set(expenses.map { calendar.startOfDay(for: $0.date) })).sorted(by: >)
    }

    /// Expenses on the given day; all expenses when `day` is nil.
    static func filter(_ expenses: [Expense], day: Date?, calendar: Calendar = .current) -> [Expense] {
        guard let day else { return expenses }
        return expenses.filter { calendar.isDate($0.date, inSameDayAs: day) }
    }
}
