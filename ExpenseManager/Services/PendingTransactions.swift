import Foundation
import OSLog

private nonisolated let logger = Logger(subsystem: PendingTransactions.appGroupID, category: "PendingTransactions")

// Shared container between the main app and the AppIntents background extension.
// Requires the App Group capability with identifier below on the main target.
enum PendingTransactions {
    nonisolated static let appGroupID = "group.com.gamebug.expmanager"
    private nonisolated static let key = "pendingTransactions"

    nonisolated static func enqueue(_ transaction: Transaction) {
        guard let defaults = UserDefaults(suiteName: appGroupID) else {
            logger.error("Failed to open App Group UserDefaults for enqueue")
            return
        }
        guard let data = try? JSONEncoder().encode(transaction) else {
            logger.error("Failed to encode transaction \(transaction.id) for enqueue")
            return
        }
        var pending = defaults.array(forKey: key) as? [Data] ?? []
        pending.append(data)
        defaults.set(pending, forKey: key)
    }

    nonisolated static func drainAll() -> [Transaction] {
        guard let defaults = UserDefaults(suiteName: appGroupID) else {
            logger.error("Failed to open App Group UserDefaults for drain")
            return []
        }
        let items = defaults.array(forKey: key) as? [Data] ?? []
        defaults.removeObject(forKey: key)
        return items.compactMap {
            do {
                return try JSONDecoder().decode(Transaction.self, from: $0)
            } catch {
                logger.error("Failed to decode pending transaction: \(error)")
                return nil
            }
        }
    }
}
