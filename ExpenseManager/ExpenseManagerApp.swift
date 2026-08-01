import SwiftUI
import AppIntents
import Dependencies

@main
@MainActor
struct ExpenseManagerApp: App {
    @Dependency(\.transactionStore) var transactionStore

    init() {
        CategoryPersistence.seedIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(transactionStore)
                .task {
                    ExpenseManagerShortcuts.updateAppShortcutParameters()
                }
        }
    }
}
