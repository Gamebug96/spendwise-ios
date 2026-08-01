import AppIntents

struct LogTransactionIntent: AppIntent {
    static var title: LocalizedStringResource = "Add Expense"
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    @Parameter(title: "Amount", requestValueDialog: IntentDialog("How much?"))
    var amount: Double

    @Parameter(title: "Category", requestValueDialog: IntentDialog("Which category?"))
    var category: CategoryEntity

    func perform() async throws -> some IntentResult & ProvidesDialog {
        CategoryPersistence.save(category.id)
        let transaction = Transaction(amount: amount, category: category.id)
        PendingTransactions.enqueue(transaction)
        return .result(dialog: IntentDialog("Added \(amount, format: .number) in \(category.id)."))
    }
}
