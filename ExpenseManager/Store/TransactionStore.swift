import Observation

@MainActor
@Observable
final class TransactionStore {
    var transactions: [Transaction] = []

    nonisolated init() {}

    func add(_ transaction: Transaction) {
        transactions.insert(transaction, at: 0)
    }
}
