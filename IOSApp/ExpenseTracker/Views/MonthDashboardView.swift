import SwiftUI
import SwiftData

enum ExpenseSort: String, CaseIterable, Identifiable {
    case chronological = "Chronological"
    case priceHigh = "Price: High to Low"
    case priceLow = "Price: Low to High"
    var id: String { rawValue }
}

struct MonthDashboardView: View {
    let monthStart: Date
    @Environment(\.modelContext) private var context
    @Environment(ExpenseActionLimiter.self) private var limiter
    @Query private var expenses: [Expense]
    @Query(sort: \Expense.date) private var allExpenses: [Expense]
    @State private var sort = ExpenseSort.chronological
    @State private var dayFilter: Date?

    init(monthStart: Date) {
        self.monthStart = monthStart
        _expenses = Query(filter: MonthSummary.predicate(for: monthStart),
                          sort: \Expense.date, order: .reverse)
    }

    private var total: Decimal { MonthSummary(expenses: expenses).total }

    private var availableDays: [Date] { ExpenseListFilter.days(in: expenses) }

    /// Active filter day, ignored if it no longer has expenses (e.g. after deleting them).
    private var activeDay: Date? {
        guard let d = dayFilter, availableDays.contains(d) else { return nil }
        return d
    }

    private var sorted: [Expense] {
        let list = ExpenseListFilter.filter(expenses, day: activeDay)
        switch sort {
        case .chronological: return list.sorted { $0.date > $1.date }
        case .priceHigh: return list.sorted { $0.price > $1.price }
        case .priceLow: return list.sorted { $0.price < $1.price }
        }
    }

    var body: some View {
        let analysis = TrendAnalysis(expenses: allExpenses, activeMonth: monthStart)
        List {
            Section {
                VStack(spacing: 4) {
                    Text("Total").font(.subheadline).foregroundStyle(.secondary)
                    Text(NumberFormat.plain(total)).font(.largeTitle.bold())
                }
                .frame(maxWidth: .infinity)
            }
            Section {
                if sorted.isEmpty {
                    Text(expenses.isEmpty ? "No purchases this month" : "No purchases on this day")
                        .foregroundStyle(.secondary)
                }
                ForEach(sorted) { expense in
                    ExpenseRow(expense: expense)
                }
                .onDelete { offsets in
                    // One limiter check per user action; extra swipes within the cooldown are ignored.
                    guard limiter.attempt() else { return }
                    let items = sorted
                    for i in offsets { context.delete(items[i]) }
                    try? context.save()
                }
            } header: {
                HStack {
                    Text("Purchases")
                    Spacer()
                    Picker("Day", selection: $dayFilter) {
                        Text("All days").tag(Date?.none)
                        ForEach(availableDays, id: \.self) {
                            Text($0.formatted(.dateTime.day().month(.abbreviated))).tag(Date?.some($0))
                        }
                    }
                    .pickerStyle(.menu)
                    .textCase(nil)
                    Picker("Sort", selection: $sort) {
                        ForEach(ExpenseSort.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .textCase(nil)
                }
            }
            Section { CategoryPieChart(expenses: expenses) }
            ComparisonSection(analysis: analysis)
            TrendChartSection(analysis: analysis)
        }
        .onChange(of: monthStart) { _, _ in dayFilter = nil }
        .scrollContentBackground(.hidden)
        .background(Color(red: 0.05, green: 0.05, blue: 0.07))
    }
}

struct ExpenseRow: View {
    let expense: Expense

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(expense.displayName)
                Text("\(expense.type.title) · \(expense.date.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Text(NumberFormat.plain(expense.price))
        }
    }
}
