import SwiftUI

struct MonthSelectorView: View {
    @Binding var selected: Date
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(MonthHelper.lastMonths(), id: \.self) { month in
                Button {
                    selected = month
                    dismiss()
                } label: {
                    HStack {
                        Text(MonthHelper.title(for: month))
                        Spacer()
                        if month == selected { Image(systemName: "checkmark") }
                    }
                }
                .foregroundStyle(.primary)
            }
            .navigationTitle("Select Month")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
