import Dependencies

struct TransactionClient {
    var add: @Sendable (Transaction) async -> Void
}

extension TransactionClient {
    nonisolated static func live(store: TransactionStore) -> Self {
        Self(add: { transaction in
            await store.add(transaction)
        })
    }
}
