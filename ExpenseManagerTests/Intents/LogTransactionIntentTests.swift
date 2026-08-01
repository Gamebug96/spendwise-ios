import Testing
@testable import ExpenseManager

struct LogTransactionIntentTests {
    @Test func performEnqueuesPendingTransaction() async throws {
        let intent = LogTransactionIntent()
        intent.amount = 500
        intent.category = CategoryEntity(id: "Food")
        _ = try await intent.perform()

        let pending = PendingTransactions.drainAll()
        let entry = try #require(pending.first, "Expected a pending transaction")
        #expect(pending.count == 1)
        #expect(entry.amount == 500)
        #expect(entry.note == "Food")
        #expect(entry.syncState == .pending)
    }
}
