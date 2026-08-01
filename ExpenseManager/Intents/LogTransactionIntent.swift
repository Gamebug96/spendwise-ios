import AppIntents

struct LogTransactionIntent: AppIntent {
    static var title: LocalizedStringResource = "Add Expense"
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Amount", requestValueDialog: IntentDialog("How much?"))
    var amount: Double

    @Parameter(title: "Category", requestValueDialog: IntentDialog("Which category?"))
    var category: CategoryEntity

    func perform() async throws -> some IntentResult & ProvidesDialog {
        currentCategoryClient().save(category.id)
        currentPendingTransactionsClient().enqueue(Transaction(amount: amount, note: category.id))
        return .result(dialog: IntentDialog("Added \(amount, format: .number) in \(category.id)."))
    }
}
