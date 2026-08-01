import AppIntents

struct ExpenseShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogTransactionIntent(),
            phrases: [
                "Add to \(.applicationName)",
                "New entry in \(.applicationName)",
                "\(.applicationName) quick add",
                "Log \(\.$category) in \(.applicationName)",
                "\(.applicationName) \(\.$category)",
            ],
            shortTitle: "Add Expense",
            systemImageName: "plus.circle.fill"
        )
    }
}
