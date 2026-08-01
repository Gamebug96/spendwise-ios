import SwiftUI
import AppIntents
import Dependencies

@main
@MainActor
struct ExpenseManagerApp: App {
    @Dependency(\.transactionStore) var transactionStore
    @Dependency(\.authStore) var authStore
    @Dependency(\.categoryClient) var categoryClient

    init() {
        categoryClient.seedIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(transactionStore)
                .environment(authStore)
                .task {
                    await authStore.resolve()
                    ExpenseManagerShortcuts.updateAppShortcutParameters()
                }
        }
    }
}
