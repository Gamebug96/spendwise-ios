import Dependencies

private nonisolated let _liveTransactionStore = TransactionStore()
private nonisolated let _liveAuthStore = AuthStore()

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

    nonisolated var authStore: AuthStore {
        _liveAuthStore
    }
}

private enum TransactionClientKey: DependencyKey {
    nonisolated static var liveValue: TransactionClient {
        @Dependency(\.apiClient) var apiClient
        return .live(apiClient: apiClient, store: _liveTransactionStore)
    }

    nonisolated static var testValue: TransactionClient {
        TransactionClient(
            logTransaction: unimplemented("TransactionClient.logTransaction"),
            retryTransaction: unimplemented("TransactionClient.retryTransaction")
        )
    }
}
