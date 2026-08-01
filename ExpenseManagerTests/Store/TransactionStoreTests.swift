import Testing
@testable import ExpenseManager

@MainActor
struct TransactionStoreTests {
    let store: TransactionStore

    init() {
        store = TransactionStore()
    }

    @Test func startsEmpty() {
        #expect(store.transactions.isEmpty)
    }

    @Test func addIncreasesCount() {
        store.add(Transaction(amount: 100, category: "food"))
        #expect(store.transactions.count == 1)
    }

    @Test func addInsertsMostRecentFirst() {
        store.add(Transaction(amount: 100, category: "food"))
        store.add(Transaction(amount: 200, category: "transport"))
        #expect(store.transactions.first?.category == "transport")
        #expect(store.transactions.last?.category == "food")
    }

    @Test("Transaction preserves amount and category",
          arguments: zip([500.0, 1200.0, 0.01], ["food", "transport", "misc"]))
    func preservesValues(amount: Double, category: String) throws {
        store.add(Transaction(amount: amount, category: category))
        let stored = try #require(store.transactions.first, "Expected a stored transaction")
        #expect(stored.amount == amount)
        #expect(stored.category == category)
    }

    @Test func eachTransactionHasUniqueID() {
        store.add(Transaction(amount: 10, category: "a"))
        store.add(Transaction(amount: 10, category: "a"))
        let ids = store.transactions.map(\.id)
        #expect(Set(ids).count == ids.count, "Transaction IDs must be unique")
    }
}
