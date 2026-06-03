import Dependencies
import Foundation

struct CategoryClient: Sendable {
    var seedIfNeeded: @Sendable () -> Void
    var loadAll: @Sendable () -> [String]
    var save: @Sendable (String) -> Void
}

// Free function so AppIntent files can resolve the client without triggering an AppIntentsMacros compiler crash.
// TODO: Remove once the AppIntentsMacros crash is fixed in a future Xcode/Swift release.
nonisolated func currentCategoryClient() -> CategoryClient {
    @Dependency(\.categoryClient) var client
    return client
}

extension CategoryClient {
    nonisolated static var live: CategoryClient {
        CategoryClient(
            seedIfNeeded: { CategoryPersistence.seedIfNeeded() },
            loadAll: { CategoryPersistence.loadAll() },
            save: { CategoryPersistence.save($0) }
        )
    }
}

private enum CategoryClientKey: DependencyKey {
    nonisolated static var liveValue: CategoryClient { .live }
    nonisolated static var testValue: CategoryClient {
        let storage = LockIsolated<[String]>([])
        return CategoryClient(
            seedIfNeeded: {},
            loadAll: { storage.value },
            save: { category in storage.withValue { $0.append(category) } }
        )
    }
}

extension DependencyValues {
    nonisolated var categoryClient: CategoryClient {
        get { self[CategoryClientKey.self] }
        set { self[CategoryClientKey.self] = newValue }
    }
}
