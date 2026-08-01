import Dependencies

// Free function so AppIntent files can resolve the client without triggering an AppIntentsMacros compiler crash.
// TODO: Remove once the AppIntentsMacros crash is fixed in a future Xcode/Swift release.
nonisolated func currentTransactionClient() -> TransactionClient {
    @Dependency(\.transactionClient) var client
    return client
}

private enum TransactionStoreKey: DependencyKey {
    nonisolated static var liveValue: TransactionStore { _sharedTransactionStore }
    nonisolated static var testValue: TransactionStore { TransactionStore() }
}

private enum AuthStoreKey: DependencyKey {
    nonisolated static var liveValue: AuthStore { _sharedAuthStore }
    nonisolated static var testValue: AuthStore { AuthStore() }
}

private nonisolated let _sharedTransactionStore = TransactionStore()
private nonisolated let _sharedAuthStore = AuthStore()

private enum TransactionClientKey: DependencyKey {
    nonisolated static var liveValue: TransactionClient {
        @Dependency(\.apiClient) var apiClient
        @Dependency(\.transactionStore) var transactionStore
        return .live(apiClient: apiClient, store: transactionStore)
    }

    nonisolated static var testValue: TransactionClient {
        TransactionClient(
            loadTransactions: unimplemented("TransactionClient.loadTransactions"),
            logTransaction: unimplemented("TransactionClient.logTransaction"),
            retryTransaction: unimplemented("TransactionClient.retryTransaction")
        )
    }
}

extension DependencyValues {
    nonisolated var transactionClient: TransactionClient {
        get { self[TransactionClientKey.self] }
        set { self[TransactionClientKey.self] = newValue }
    }

    nonisolated var transactionStore: TransactionStore {
        get { self[TransactionStoreKey.self] }
        set { self[TransactionStoreKey.self] = newValue }
    }

    nonisolated var authStore: AuthStore {
        get { self[AuthStoreKey.self] }
        set { self[AuthStoreKey.self] = newValue }
    }
}
