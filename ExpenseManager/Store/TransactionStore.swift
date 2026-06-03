import Foundation
import Observation

@MainActor
@Observable
final class TransactionStore {
    private(set) var transactions: [Transaction] = []
    private(set) var latestSnapshot: BudgetSnapshot?

    nonisolated init() {}

    func addOptimistic(_ transaction: Transaction) {
        transactions.insert(transaction, at: 0)
    }

    func confirmSynced(localID: UUID, with confirmed: Transaction, snapshot: BudgetSnapshot) {
        guard let index = transactions.firstIndex(where: { $0.id == localID }) else { return }
        transactions[index] = confirmed
        latestSnapshot = snapshot
    }

    func markFailed(localID: UUID) {
        guard let index = transactions.firstIndex(where: { $0.id == localID }) else { return }
        transactions[index].syncState = .failed
    }

    func markPending(localID: UUID) {
        guard let index = transactions.firstIndex(where: { $0.id == localID }) else { return }
        transactions[index].syncState = .pending
    }

    func add(_ transaction: Transaction) {
        transactions.insert(transaction, at: 0)
    }

    func updateSnapshot(_ snapshot: BudgetSnapshot) {
        latestSnapshot = snapshot
    }

    func reset() {
        transactions = []
        latestSnapshot = nil
    }
}
