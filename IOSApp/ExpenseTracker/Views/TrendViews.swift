import SwiftUI
import Charts

extension ExpenseType {
    var chartColor: Color {
        switch self {
        case .groceries: .green
        case .transport: .blue
        case .dining: .orange
        case .entertainment: .purple
        case .utilities: .yellow
        case .other: .pink
        }
    }
}

private extension Comparison {
    var color: Color {
        switch level {
        case .muchLower: .green
        case .muchHigher: .red
        case .neutral: .gray
        }
    }
}

struct ComparisonSection: View {
    let analysis: TrendAnalysis

    var body: some View {
        Section {
            if analysis.baselineCount == 0 {
                Text("Not enough history to compare yet")
                    .foregroundStyle(.secondary)
            } else {
                row("Total spending", analysis.comparison(for: nil))
                ForEach(analysis.activeTypes) { type in
                    row(type.title, analysis.comparison(for: type))
                }
            }
        } header: {
            Text(analysis.baselineCount == 0
                 ? "Compared to previous months"
                 : "Vs. average of previous \(analysis.baselineCount) month\(analysis.baselineCount == 1 ? "" : "s")")
                .textCase(nil)
        }
    }

    private func row(_ title: String, _ c: Comparison) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text("avg \(NumberFormat.plain(c.average))")
                .font(.caption).foregroundStyle(.secondary)
            Text(c.text)
                .font(.body.monospacedDigit().bold())
                .foregroundStyle(c.color)
                .frame(minWidth: 64, alignment: .trailing)
        }
    }
}

struct TrendChartSection: View {
    enum Mode: String, CaseIterable, Identifiable {
        case share = "Category share"
        case total = "Total spending"
        var id: String { rawValue }
    }

    let analysis: TrendAnalysis
    @State private var mode = Mode.share

    var body: some View {
        Section {
            Picker("Plot", selection: $mode) {
                ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            switch mode {
            case .share: shareChart
            case .total: totalChart
            }
        } header: {
            Text("Trends").textCase(nil)
        }
    }

    @ViewBuilder private var shareChart: some View {
        let points = analysis.sharePoints
        if points.isEmpty {
            empty
        } else {
            Chart(points) { p in
                if let type = p.type {
                    LineMark(x: .value("Month", p.month, unit: .month),
                             y: .value("Share", p.value),
                             series: .value("Category", type.title))
                        .foregroundStyle(type.chartColor)
                    PointMark(x: .value("Month", p.month, unit: .month),
                              y: .value("Share", p.value))
                        .foregroundStyle(type.chartColor)
                }
            }
            .chartYScale(domain: 0...1)
            .chartYAxis {
                AxisMarks(values: [0, 0.25, 0.5, 0.75, 1]) { v in
                    AxisGridLine()
                    AxisValueLabel { if let d = v.as(Double.self) { Text(NumberFormat.percent(d)) } }
                }
            }
            .chartXAxis { monthAxis }
            .frame(height: 220)

            legend
        }
    }

    @ViewBuilder private var totalChart: some View {
        let points = analysis.totalPoints
        if points.isEmpty {
            empty
        } else {
            Chart(points) { p in
                LineMark(x: .value("Month", p.month, unit: .month), y: .value("Total", p.value))
                    .foregroundStyle(.cyan)
                PointMark(x: .value("Month", p.month, unit: .month), y: .value("Total", p.value))
                    .foregroundStyle(.cyan)
            }
            .chartYScale(domain: .automatic(includesZero: true))
            .chartXAxis { monthAxis }
            .frame(height: 220)
        }
    }

    private var monthAxis: some AxisContent {
        AxisMarks(values: .stride(by: .month)) { _ in
            AxisGridLine()
            AxisValueLabel(format: .dateTime.month(.narrow))
        }
    }

    private var legend: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), alignment: .leading)], alignment: .leading, spacing: 6) {
            ForEach(ExpenseType.allCases) { type in
                HStack(spacing: 6) {
                    Circle().fill(type.chartColor).frame(width: 10, height: 10)
                    Text(type.title).font(.caption)
                }
            }
        }
    }

    private var empty: some View {
        Text("No data to plot yet")
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, minHeight: 80)
    }
}
