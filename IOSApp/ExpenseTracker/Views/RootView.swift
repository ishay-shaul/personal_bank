import SwiftUI

struct RootView: View {
    @State private var selectedMonth = MonthHelper.startOfMonth(.now)
    @State private var showingMonthSelector = false
    @State private var showingAdd = false
    @State private var actionLimiter = ExpenseActionLimiter()

    var body: some View {
        NavigationStack {
            MonthDashboardView(monthStart: selectedMonth)
                .id(selectedMonth)
                .navigationTitle(MonthHelper.title(for: selectedMonth))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showingMonthSelector = true } label: {
                            Image(systemName: "calendar")
                        }
                        .accessibilityLabel("Select month")
                    }
                    ToolbarItem(placement: .topBarLeading) {
                        Button { showingAdd = true } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("Add expense")
                    }
                }
        }
        .sheet(isPresented: $showingMonthSelector) {
            MonthSelectorView(selected: $selectedMonth)
        }
        .sheet(isPresented: $showingAdd) {
            AddExpenseView()
        }
        .environment(actionLimiter)
        .preferredColorScheme(.dark)
    }
}
