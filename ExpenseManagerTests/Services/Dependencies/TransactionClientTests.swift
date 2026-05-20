import Testing
@testable import ExpenseManager

@MainActor
struct TransactionClientTests {
    @Test func liveClientForwardsAddToStore() async {
        let store = TransactionStore()
        let client = TransactionClient.live(store: store)
        await client.add(Transaction(amount: 300, category: "groceries"))
        #expect(store.transactions.count == 1)
        #expect(store.transactions.first?.amount == 300)
        #expect(store.transactions.first?.category == "groceries")
    }

    @Test func liveClientPreservesMostRecentFirstOrdering() async {
        let store = TransactionStore()
        let client = TransactionClient.live(store: store)
        await client.add(Transaction(amount: 100, category: "first"))
        await client.add(Transaction(amount: 200, category: "second"))
        #expect(store.transactions.first?.category == "second")
        #expect(store.transactions.last?.category == "first")
    }

    @Test func liveClientAccumulatesMultipleTransactions() async {
        let store = TransactionStore()
        let client = TransactionClient.live(store: store)
        for i in 1...5 {
            await client.add(Transaction(amount: Double(i) * 10, category: "item\(i)"))
        }
        #expect(store.transactions.count == 5)
    }
}
