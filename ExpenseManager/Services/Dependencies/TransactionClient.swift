import Dependencies
import Foundation

struct TransactionClient: Sendable {
    var logTransaction: @Sendable (UUID, Double, String?) async -> Void
    var retryTransaction: @Sendable (UUID, Transaction) async -> Void
}

extension TransactionClient {
    nonisolated static func live(apiClient: APIClient, store: TransactionStore) -> Self {
        Self(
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
                    let snapshot = response.budget_snapshot.toDomain()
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
                    let snapshot = response.budget_snapshot.toDomain()
                    await store.confirmSynced(localID: localID, with: confirmed, snapshot: snapshot)
                } catch {
                    await store.markFailed(localID: localID)
                }
            }
        )
    }
}
