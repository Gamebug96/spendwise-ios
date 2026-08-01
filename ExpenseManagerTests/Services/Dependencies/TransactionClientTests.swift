import Foundation
import Testing
@testable import ExpenseManager

@MainActor
struct TransactionClientTests {
    @Test func logTransactionAddsOptimisticRowThenConfirms() async {
        let store = TransactionStore()
        let userID = UUID()

        let mockAPI = APIClient(
            login: { _, _ in fatalError() },
            register: { _ in fatalError() },
            createTransaction: { _, request in
                TransactionCreateAPIResponse(
                    transaction: TransactionResponseDTO(
                        id: UUID(),
                        amount: "\(request.amount)",
                        note: request.note,
                        status: "safe",
                        was_aware: nil,
                        awareness_note: nil,
                        created_at: "2026-05-20T10:00:00+00:00"
                    ),
                    budget_snapshot: BudgetSnapshotDTO(
                        lifestyle_budget: "12000",
                        total_spent: "300",
                        remaining_budget: "11700",
                        budget_used_pct: "2.5"
                    )
                )
            }
        )

        let client = TransactionClient.live(apiClient: mockAPI, store: store)
        await client.logTransaction(userID, 300, "groceries")

        #expect(store.transactions.count == 1)
        #expect(store.transactions.first?.syncState == .synced)
        #expect(store.transactions.first?.status == .safe)
        #expect(store.transactions.first?.note == "groceries")
        #expect(store.latestSnapshot != nil)
    }

    @Test func logTransactionMarksFailedOnAPIError() async {
        let store = TransactionStore()
        let userID = UUID()

        let mockAPI = APIClient(
            login: { _, _ in fatalError() },
            register: { _ in fatalError() },
            createTransaction: { _, _ in
                throw APIError.networkError(URLError(.notConnectedToInternet))
            }
        )

        let client = TransactionClient.live(apiClient: mockAPI, store: store)
        await client.logTransaction(userID, 100, "coffee")

        #expect(store.transactions.count == 1)
        #expect(store.transactions.first?.syncState == .failed)
        #expect(store.transactions.first?.status == nil)
    }

    @Test func retryTransactionRecoverAfterFailure() async {
        let store = TransactionStore()
        let userID = UUID()

        let counter = CallCounter()
        let mockAPI = APIClient(
            login: { _, _ in fatalError() },
            register: { _ in fatalError() },
            createTransaction: { _, request in
                let count = await counter.increment()
                if count == 1 {
                    throw APIError.networkError(URLError(.notConnectedToInternet))
                }
                return TransactionCreateAPIResponse(
                    transaction: TransactionResponseDTO(
                        id: UUID(),
                        amount: "\(request.amount)",
                        note: request.note,
                        status: "warning",
                        was_aware: nil,
                        awareness_note: nil,
                        created_at: "2026-05-20T10:00:00+00:00"
                    ),
                    budget_snapshot: BudgetSnapshotDTO(
                        lifestyle_budget: "12000",
                        total_spent: "500",
                        remaining_budget: "11500",
                        budget_used_pct: "4.17"
                    )
                )
            }
        )

        let client = TransactionClient.live(apiClient: mockAPI, store: store)

        await client.logTransaction(userID, 500, "dinner")
        #expect(store.transactions.first?.syncState == .failed)

        let failedTransaction = store.transactions.first!
        await client.retryTransaction(userID, failedTransaction)

        #expect(store.transactions.count == 1)
        #expect(store.transactions.first?.syncState == .synced)
        #expect(store.transactions.first?.status == .warning)
    }
}

private actor CallCounter {
    var value = 0
    func increment() -> Int {
        value += 1
        return value
    }
}
