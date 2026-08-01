import Dependencies
import Foundation
import OSLog

private nonisolated let pendingLogger = Logger(subsystem: appGroupID, category: "PendingTransactionsClient")
private nonisolated let appGroupID = "group.com.gamebug.expmanager"
private nonisolated let pendingKey = "pendingTransactions"

struct PendingTransactionsClient: Sendable {
    var enqueue: @Sendable (Transaction) -> Void
    /// Removes and returns the first queued item atomically. Returns nil when empty.
    var dequeueFirst: @Sendable () -> Transaction?
}

// Free function so AppIntent files can resolve the client without triggering an AppIntentsMacros compiler crash.
// TODO: Remove once the AppIntentsMacros crash is fixed in a future Xcode/Swift release.
nonisolated func currentPendingTransactionsClient() -> PendingTransactionsClient {
    @Dependency(\.pendingTransactionsClient) var client
    return client
}

extension PendingTransactionsClient {
    nonisolated static var live: PendingTransactionsClient {
        PendingTransactionsClient(
            enqueue: { transaction in
                guard let defaults = UserDefaults(suiteName: appGroupID) else {
                    pendingLogger.error("Failed to open App Group UserDefaults for enqueue")
                    return
                }
                guard let data = try? JSONEncoder().encode(transaction) else {
                    pendingLogger.error("Failed to encode transaction \(transaction.id) for enqueue")
                    return
                }
                var pending = defaults.array(forKey: pendingKey) as? [Data] ?? []
                pending.append(data)
                defaults.set(pending, forKey: pendingKey)
            },
            dequeueFirst: {
                guard let defaults = UserDefaults(suiteName: appGroupID) else {
                    pendingLogger.error("Failed to open App Group UserDefaults for dequeue")
                    return nil
                }
                var items = defaults.array(forKey: pendingKey) as? [Data] ?? []
                guard !items.isEmpty else { return nil }
                let firstData = items.removeFirst()
                defaults.set(items, forKey: pendingKey)
                do {
                    return try JSONDecoder().decode(Transaction.self, from: firstData)
                } catch {
                    pendingLogger.error("Failed to decode pending transaction: \(error)")
                    return nil
                }
            }
        )
    }
}

private enum PendingTransactionsClientKey: DependencyKey {
    nonisolated static var liveValue: PendingTransactionsClient { .live }
    nonisolated static var testValue: PendingTransactionsClient {
        let storage = LockIsolated<[Transaction]>([])
        return PendingTransactionsClient(
            enqueue: { transaction in
                storage.withValue { $0.append(transaction) }
            },
            dequeueFirst: {
                storage.withValue { items in
                    guard !items.isEmpty else { return nil }
                    return items.removeFirst()
                }
            }
        )
    }
}

extension DependencyValues {
    nonisolated var pendingTransactionsClient: PendingTransactionsClient {
        get { self[PendingTransactionsClientKey.self] }
        set { self[PendingTransactionsClientKey.self] = newValue }
    }
}
