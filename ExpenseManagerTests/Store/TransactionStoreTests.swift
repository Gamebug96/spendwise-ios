import Foundation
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
        #expect(store.latestSnapshot == nil)
    }

    @Test func addIncreasesCount() {
        store.add(Transaction(amount: 100, note: "food"))
        #expect(store.transactions.count == 1)
    }

    @Test func addInsertsMostRecentFirst() {
        store.add(Transaction(amount: 100, note: "food"))
        store.add(Transaction(amount: 200, note: "transport"))
        #expect(store.transactions.first?.note == "transport")
        #expect(store.transactions.last?.note == "food")
    }

    @Test("Transaction preserves amount and note",
          arguments: zip([500.0, 1200.0, 0.01], ["food", "transport", "misc"]))
    func preservesValues(amount: Double, note: String) throws {
        store.add(Transaction(amount: amount, note: note))
        let stored = try #require(store.transactions.first, "Expected a stored transaction")
        #expect(stored.amount == amount)
        #expect(stored.note == note)
    }

    @Test func eachTransactionHasUniqueID() {
        store.add(Transaction(amount: 10, note: "a"))
        store.add(Transaction(amount: 10, note: "a"))
        let ids = store.transactions.map(\.id)
        #expect(Set(ids).count == ids.count, "Transaction IDs must be unique")
    }

    // MARK: - Optimistic Flow

    @Test func addOptimisticInsertsPendingTransaction() {
        let transaction = Transaction(amount: 50, note: "coffee")
        store.addOptimistic(transaction)
        #expect(store.transactions.count == 1)
        #expect(store.transactions.first?.syncState == .pending)
        #expect(store.transactions.first?.status == nil)
    }

    @Test func confirmSyncedReplacesOptimisticRow() {
        let optimistic = Transaction(amount: 50, note: "coffee")
        store.addOptimistic(optimistic)

        let confirmed = Transaction(
            id: UUID(),
            amount: 50,
            note: "coffee",
            status: .safe,
            wasAware: nil,
            awarenessNote: nil,
            createdAt: .now
        )
        let snapshot = BudgetSnapshot(
            lifestyleBudget: 12000,
            totalSpent: 50,
            remainingBudget: 11950,
            budgetUsedPercent: 0.42
        )

        store.confirmSynced(localID: optimistic.id, with: confirmed, snapshot: snapshot)

        #expect(store.transactions.count == 1)
        #expect(store.transactions.first?.syncState == .synced)
        #expect(store.transactions.first?.status == .safe)
        #expect(store.transactions.first?.id == confirmed.id)
        #expect(store.latestSnapshot != nil)
        #expect(store.latestSnapshot?.totalSpent == 50)
    }

    @Test func markFailedSetsFailedState() {
        let transaction = Transaction(amount: 50, note: "coffee")
        store.addOptimistic(transaction)
        store.markFailed(localID: transaction.id)
        #expect(store.transactions.first?.syncState == .failed)
    }

    @Test func markPendingResetsToPending() {
        let transaction = Transaction(amount: 50, note: "coffee")
        store.addOptimistic(transaction)
        store.markFailed(localID: transaction.id)
        store.markPending(localID: transaction.id)
        #expect(store.transactions.first?.syncState == .pending)
    }
}
