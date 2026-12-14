import Foundation

enum ChangeLevel: Equatable {
    case muchLower   // 50% or more below the average
    case muchHigher  // 50% or more above the average
    case neutral     // in between, or no baseline
}

/// A month's spending compared to the average of the previous months.
struct Comparison: Equatable {
    let current: Decimal
    let average: Decimal
    /// (current - average) / average. nil when there is no baseline (average is 0).
    let change: Double?

    var level: ChangeLevel {
        guard let change else { return .neutral }
        if change <= -0.5 { return .muchLower }
        if change >= 0.5 { return .muchHigher }
        return .neutral
    }

    var text: String {
        guard let change else { return "n/a" }
        let rounded = Int((change * 100).rounded())
        return rounded > 0 ? "+\(rounded)%" : "\(rounded)%"
    }
}

struct TrendPoint: Identifiable {
    let month: Date
    let type: ExpenseType?   // nil = total spending
    let value: Double        // share (0...1) for categories, amount for total
    var id: String { "\(month.timeIntervalSince1970)-\(type?.rawValue ?? "total")" }
}

/// Pure logic for comparing the active month to the preceding months and for the trend plot.
struct TrendAnalysis {
    /// Months in the plot window (oldest first), limited to months from the first recorded expense onward.
    let months: [Date]
    /// How many previous months were used for the average (0...11).
    let baselineCount: Int

    private let totals: [Date: Decimal]
    private let byType: [Date: [ExpenseType: Decimal]]
    private let activeMonth: Date
    private let baseline: [Date]

    init(expenses: [Expense], activeMonth: Date, calendar: Calendar = .current) {
        let active = MonthHelper.startOfMonth(activeMonth, calendar: calendar)
        self.activeMonth = active

        var totals: [Date: Decimal] = [:]
        var byType: [Date: [ExpenseType: Decimal]] = [:]
        var earliest: Date?
        for e in expenses {
            let m = MonthHelper.startOfMonth(e.date, calendar: calendar)
            totals[m, default: 0] += e.price
            byType[m, default: [:]][e.type, default: 0] += e.price
            if earliest == nil || m < earliest! { earliest = m }
        }
        self.totals = totals
        self.byType = byType

        // Window: the active month and the 11 before it, skipping months before any data exists
        // (they would drag the average down artificially).
        let window = (0..<MonthHelper.monthsKept).reversed().compactMap {
            calendar.date(byAdding: .month, value: -$0, to: active)
        }
        let observed = window.filter { earliest != nil && $0 >= earliest! }
        self.months = observed
        self.baseline = observed.filter { $0 < active }
        self.baselineCount = baseline.count
    }

    func comparison(for type: ExpenseType?) -> Comparison {
        let current = amount(type, in: activeMonth)
        guard !baseline.isEmpty else { return Comparison(current: current, average: 0, change: nil) }
        let sum = baseline.reduce(Decimal.zero) { $0 + amount(type, in: $1) }
        let average = sum / Decimal(baseline.count)
        let change: Double? = average > 0 ? ((current - average) / average).doubleValue : nil
        return Comparison(current: current, average: average, change: change)
    }

    /// Categories worth listing: any spending this month or in the baseline.
    var activeTypes: [ExpenseType] {
        ExpenseType.allCases.filter { type in
            amount(type, in: activeMonth) > 0 || baseline.contains { amount(type, in: $0) > 0 }
        }
    }

    /// Share of each month's total spent per category. Months with no spending are skipped (no division by zero).
    var sharePoints: [TrendPoint] {
        months.flatMap { month -> [TrendPoint] in
            let total = amount(nil, in: month)
            guard total > 0 else { return [] }
            return ExpenseType.allCases.compactMap { type in
                let sum = amount(type, in: month)
                guard sum > 0 else { return nil }
                return TrendPoint(month: month, type: type, value: (sum / total).doubleValue)
            }
        }
    }

    var totalPoints: [TrendPoint] {
        months.map { TrendPoint(month: $0, type: nil, value: amount(nil, in: $0).doubleValue) }
    }

    private func amount(_ type: ExpenseType?, in month: Date) -> Decimal {
        guard let type else { return totals[month] ?? 0 }
        return byType[month]?[type] ?? 0
    }
}
