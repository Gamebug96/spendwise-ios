import AppIntents
import WidgetKit

struct LogTransactionIntent: AppIntent {
    static let title: LocalizedStringResource = "Add Expense"
    static let description = IntentDescription("Logs an expense.")
    static let authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed
    static let openAppWhenRun: Bool = false

    @Parameter(
        title: "Amount",
        inclusiveRange: (0.01, 1_000_000),
        requestValueDialog: IntentDialog("How much?")
    )
    var amount: Double

    @Parameter(
        title: "Category",
        requestValueDialog: IntentDialog("Which category?")
    )
    var category: CategoryEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Add \(\.$amount) to \(\.$category)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let wasNewCategory = !currentCategoryClient().loadAll().contains {
            $0.caseInsensitiveCompare(category.id) == .orderedSame
        }
        currentCategoryClient().save(category.id)
        currentPendingTransactionsClient().enqueue(Transaction(amount: amount, note: category.id))
        WidgetCenter.shared.reloadAllTimelines()

        if wasNewCategory {
            ExpenseShortcuts.updateAppShortcutParameters()
        }

        return .result(
            dialog: IntentDialog("Added \(amount, format: .currency(code: "INR")) to \(category.id).")
        )
    }
}
