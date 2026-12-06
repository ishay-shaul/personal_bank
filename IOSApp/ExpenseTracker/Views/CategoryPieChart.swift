import SwiftUI
import Charts

struct CategorySlice: Identifiable {
    let type: ExpenseType
    let amount: Decimal
    let fraction: Double
    var id: ExpenseType { type }
}

struct CategoryPieChart: View {
    let expenses: [Expense]

    private var slices: [CategorySlice] { MonthSummary(expenses: expenses).slices }

    var body: some View {
        if slices.isEmpty {
            Text("No expenses this month")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 120)
        } else {
            VStack(spacing: 12) {
                Chart(slices) { slice in
                    SectorMark(angle: .value("Amount", slice.amount.doubleValue),
                               innerRadius: .ratio(0.5), angularInset: 1)
                        .foregroundStyle(by: .value("Type", slice.type.title))
                }
                .chartLegend(.hidden)
                .frame(height: 200)

                VStack(alignment: .leading, spacing: 4) {
                    ForEach(slices) { slice in
                        Text("\(NumberFormat.percent(slice.fraction)) \(slice.type.title)")
                            .font(.subheadline)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
