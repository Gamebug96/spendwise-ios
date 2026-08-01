import AppIntents

struct ExpenseManagerShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogTransactionIntent(),
            phrases: [
                "\(.applicationName) expense",
                "\(.applicationName) new expense",
                "\(.applicationName) spending",
                "\(.applicationName) new spending",
            ],
            shortTitle: "Add Expense",
            systemImageName: "dollarsign.circle.fill"
        )
    }
}
