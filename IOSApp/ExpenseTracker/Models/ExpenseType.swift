import Foundation

enum ExpenseType: String, Codable, CaseIterable, Identifiable {
    case groceries, transport, dining, entertainment, utilities, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .groceries: "Groceries"
        case .transport: "Transport"
        case .dining: "Dining"
        case .entertainment: "Entertainment"
        case .utilities: "Utilities"
        case .other: "Other"
        }
    }
}
