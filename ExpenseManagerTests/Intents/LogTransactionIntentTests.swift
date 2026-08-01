import Dependencies
import Testing
@testable import ExpenseManager

struct LogTransactionIntentTests {
    @Test func performEnqueuesPendingTransaction() async throws {
        let storage = LockIsolated<[Transaction]>([])

        try await withDependencies {
            $0.pendingTransactionsClient = PendingTransactionsClient(
                enqueue: { transaction in storage.withValue { $0.append(transaction) } },
                dequeueFirst: { storage.withValue { items in
                    guard !items.isEmpty else { return nil }
                    return items.removeFirst()
                }}
            )
            $0.categoryClient = CategoryClient(
                seedIfNeeded: {},
                loadAll: { [] },
                save: { _ in }
            )
        } operation: {
            let intent = LogTransactionIntent()
            intent.amount = 500
            intent.category = CategoryEntity(id: "Food")
            _ = try await intent.perform()
        }

        let pending = storage.value
        let entry = try #require(pending.first, "Expected a pending transaction")
        #expect(pending.count == 1)
        #expect(entry.amount == 500)
        #expect(entry.note == "Food")
        #expect(entry.syncState == .pending)
    }
}
