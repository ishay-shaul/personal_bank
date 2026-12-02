import Foundation
import SwiftData

enum RetentionCleaner {
    /// Deletes expenses older than 12 months.
    @MainActor
    static func purge(in context: ModelContext, now: Date = .now) {
        let cutoff = MonthHelper.retentionCutoff(from: now)
        do {
            try context.delete(model: Expense.self, where: #Predicate<Expense> { $0.date < cutoff })
            try context.save()
        } catch {
            assertionFailure("Retention cleanup failed: \(error)")
        }
    }
}
