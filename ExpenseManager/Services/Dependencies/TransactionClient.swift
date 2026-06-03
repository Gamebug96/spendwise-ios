import Dependencies
import Foundation

struct TransactionClient: Sendable {
    var loadTransactions: @Sendable (UUID) async -> Void
    var logTransaction: @Sendable (UUID, Double, String?) async -> Void
    var retryTransaction: @Sendable (UUID, Transaction) async -> Void
}

extension TransactionClient {
    nonisolated static func live(apiClient: APIClient, store: TransactionStore) -> Self {
        Self(
            loadTransactions: { userID in
                do {
                    let response = try await apiClient.getTransactions(userID)
                    let transactions = response.transactions.map { $0.toDomain() }
                    await store.replaceTransactions(transactions)
                } catch {
                    // Non-fatal: if load fails, in-session transactions still work
                }
            },
            logTransaction: { userID, amount, note in
                let optimistic = Transaction(amount: amount, note: note)
                let localID = optimistic.id

                await store.addOptimistic(optimistic)

                do {
                    let response = try await apiClient.createTransaction(
                        userID,
                        TransactionCreateRequest(amount: amount, note: note)
                    )
                    let confirmed = response.transaction.toDomain()
                    let snapshot = response.budgetSnapshot.toDomain()
                    await store.confirmSynced(localID: localID, with: confirmed, snapshot: snapshot)
                } catch {
                    await store.markFailed(localID: localID)
                }
            },
            retryTransaction: { userID, transaction in
                let localID = transaction.id
                await store.markPending(localID: localID)

                do {
                    let response = try await apiClient.createTransaction(
                        userID,
                        TransactionCreateRequest(amount: transaction.amount, note: transaction.note)
                    )
                    let confirmed = response.transaction.toDomain()
                    let snapshot = response.budgetSnapshot.toDomain()
                    await store.confirmSynced(localID: localID, with: confirmed, snapshot: snapshot)
                } catch {
                    await store.markFailed(localID: localID)
                }
            }
        )
    }
}
