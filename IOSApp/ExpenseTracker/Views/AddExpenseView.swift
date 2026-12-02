import SwiftUI
import SwiftData

struct AddExpenseView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State private var date = Date.now
    @State private var name = ""
    @State private var priceText = ""
    @State private var type = ExpenseType.other

    private var parsedPrice: Decimal? { ExpenseValidator.parsePrice(priceText) }
    private var showPriceError: Bool {
        !priceText.trimmingCharacters(in: .whitespaces).isEmpty && parsedPrice == nil
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Date", selection: $date,
                           in: MonthHelper.retentionCutoff()...Date.now,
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
                        Text("Enter a number greater than 0")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
                Picker("Type", selection: $type) {
                    ForEach(ExpenseType.allCases) { Text($0.title).tag($0) }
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
        guard let expense = Expense(date: date, name: ExpenseValidator.sanitizedName(name), price: price, type: type) else { return }
        context.insert(expense)
        try? context.save()
        dismiss()
    }
}
