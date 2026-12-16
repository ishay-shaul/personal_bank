import Foundation

enum MonthHelper {
    static let monthsKept = 12

    static func startOfMonth(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }

    static func endOfMonth(_ start: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .month, value: 1, to: start) ?? start
    }

    /// Start dates of the last 12 months, current month first.
    static func lastMonths(from now: Date = .now, calendar: Calendar = .current) -> [Date] {
        let current = startOfMonth(now, calendar: calendar)
        return (0..<monthsKept).compactMap { calendar.date(byAdding: .month, value: -$0, to: current) }
    }

    /// Earliest date allowed for an expense / retained by the app.
    static func retentionCutoff(from now: Date = .now, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .month, value: -monthsKept, to: now) ?? now
    }

    /// Dates selectable when adding an expense: start of the day 12 months ago through now.
    /// Matches the retention cutoff so a saved expense is never purged immediately.
    static func allowedDateRange(now: Date = .now, calendar: Calendar = .current) -> ClosedRange<Date> {
        calendar.startOfDay(for: retentionCutoff(from: now, calendar: calendar))...now
    }

    static func title(for monthStart: Date) -> String {
        monthStart.formatted(.dateTime.month(.wide).year())
    }
}
