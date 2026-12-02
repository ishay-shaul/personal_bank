import SwiftUI
import SwiftData
import Foundation

@main
struct ExpenseTrackerApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try Self.makeProtectedContainer()
        } catch {
            // Do not interpolate the error: it could echo store contents/paths.
            fatalError("Could not create ModelContainer")
        }
        let context = container.mainContext
        RetentionCleaner.purge(in: context)
    }

    /// Local-only store: no CloudKit, in a directory protected with FileProtectionType.complete.
    private static func makeProtectedContainer() throws -> ModelContainer {
        let fm = FileManager.default
        let dir = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                             appropriateFor: nil, create: true)
            .appendingPathComponent("SecureStore", isDirectory: true)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true,
                               attributes: [.protectionKey: FileProtectionType.complete])
        // Protect the directory (new files inherit) and exclude it from backups.
        try fm.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: dir.path)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var mutableDir = dir
        try? mutableDir.setResourceValues(values)

        let storeURL = dir.appendingPathComponent("Expenses.store")
        let config = ModelConfiguration(url: storeURL, cloudKitDatabase: .none)
        let container = try ModelContainer(for: Expense.self, configurations: config)

        // Explicitly protect the store and its SQLite sidecar files.
        for suffix in ["", "-wal", "-shm"] {
            let path = storeURL.path + suffix
            if fm.fileExists(atPath: path) {
                try fm.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: path)
            }
        }
        return container
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}
