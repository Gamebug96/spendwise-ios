import Dependencies

// Owned by the DI container; never exposed as .shared
private nonisolated let _liveTransactionStore = TransactionStore()

// Free function so AppIntent files can resolve the client without triggering an AppIntentsMacros compiler crash.
// TODO: Remove once the AppIntentsMacros crash is fixed in a future Xcode/Swift release.
nonisolated func currentTransactionClient() -> TransactionClient {
    @Dependency(\.transactionClient) var client
    return client
}

extension DependencyValues {
    nonisolated var transactionClient: TransactionClient {
        get { self[TransactionClientKey.self] }
        set { self[TransactionClientKey.self] = newValue }
    }

    nonisolated var transactionStore: TransactionStore {
        _liveTransactionStore
    }
}

private enum TransactionClientKey: DependencyKey {
    nonisolated static var liveValue: TransactionClient {
        .live(store: _liveTransactionStore)
    }

    nonisolated static var testValue: TransactionClient {
        TransactionClient(add: { _ in })
    }
}
