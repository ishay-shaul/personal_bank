import SwiftUI
import SwiftData

struct AddExpenseView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var date = Date.now
    @State private var name = ""
    @State private var priceText = ""
    @State private var type = ExpenseType.other
    @State private var showWait = false
    @Environment(ExpenseActionLimiter.self) private var limiter

    private var parsedPrice: Decimal? { ExpenseValidator.parsePrice(priceText) }
    private var showPriceError: Bool {
        !priceText.trimmingCharacters(in: .whitespaces).isEmpty && parsedPrice == nil
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Date", selection: $date,
                           in: MonthHelper.allowedDateRange(),
                           displayedComponents: .date)
                TextField("Name", text: $name)
                    .onChange(of: name) { _, new in
                        if new.count > ExpenseValidator.maxNameLength {
                            name = String(new.prefix(ExpenseValidator.maxNameLength))
                        }
                    }
                VStack(alignment: .leading, spacing: 4) {
                    TextField("Price", text: $priceText)
                        .keyboardType(.decimalPad)
                    if showPriceError {
                        Text("Enter a number from 0.01 to 1000000")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
                Picker("Type", selection: $type) {
                    ForEach(ExpenseType.allCases) { Text($0.title).tag($0) }
                }
                if showWait {
                    Text("Please wait a moment")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
            .navigationTitle("Add Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(parsedPrice == nil)
                }
            }
        }
    }

    private func save() {
        guard let price = parsedPrice else { return }
        let now = Date.now
        guard MonthHelper.allowedDateRange(now: now).contains(date) else { return }
        guard let expense = Expense(date: date, name: ExpenseValidator.sanitizedName(name), price: price, type: type) else { return }
        // Rate limit: keep the sheet and entered data open when blocked.
        guard limiter.attempt() else {
            showWait = true
            Task {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                showWait = false
            }
            return
        }
        context.insert(expense)
        try? context.save()
        dismiss()
    }
}
