import Dependencies
import Foundation

private nonisolated let appSignalsGroupID = "group.com.gamebug.expmanager"
private nonisolated let quickAddPendingKey = "quickAddPending"

struct AppSignalsClient: Sendable {
    var requestQuickAdd: @Sendable () -> Void
    /// Reads and atomically clears the quickAdd flag. Returns true if it was set.
    var consumeQuickAddRequest: @Sendable () -> Bool
}

extension AppSignalsClient {
    nonisolated static var live: AppSignalsClient {
        AppSignalsClient(
            requestQuickAdd: {
                UserDefaults(suiteName: appSignalsGroupID)?.set(true, forKey: quickAddPendingKey)
            },
            consumeQuickAddRequest: {
                guard let ud = UserDefaults(suiteName: appSignalsGroupID) else { return false }
                let wasSet = ud.bool(forKey: quickAddPendingKey)
                if wasSet { ud.set(false, forKey: quickAddPendingKey) }
                return wasSet
            }
        )
    }
}

private enum AppSignalsClientKey: DependencyKey {
    nonisolated static var liveValue: AppSignalsClient { .live }
    nonisolated static var testValue: AppSignalsClient {
        let storage = LockIsolated(false)
        return AppSignalsClient(
            requestQuickAdd: { storage.setValue(true) },
            consumeQuickAddRequest: {
                storage.withValue { flag in
                    let prior = flag
                    flag = false
                    return prior
                }
            }
        )
    }
}

extension DependencyValues {
    nonisolated var appSignalsClient: AppSignalsClient {
        get { self[AppSignalsClientKey.self] }
        set { self[AppSignalsClientKey.self] = newValue }
    }
}
