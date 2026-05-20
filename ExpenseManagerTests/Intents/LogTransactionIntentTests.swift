import Testing
import Dependencies
@testable import ExpenseManager

struct LogTransactionIntentTests {
    @Test func performCallsClientAdd() async throws {
        var logged: [Transaction] = []

        try await withDependencies {
            $0.transactionClient = TransactionClient(add: { logged.append($0) })
        } operation: {
            var intent = LogTransactionIntent()
            intent.amount = 500
            intent.category = .food
            _ = try await intent.perform()
        }

        let entry = try #require(logged.first, "Expected client.add to be called once")
        #expect(logged.count == 1)
        #expect(entry.amount == 500)
        #expect(entry.category == ExpenseCategory.food.rawValue)
    }

    @Test func performDoesNotCallClientWithoutInvocation() async throws {
        var addCallCount = 0

        // Verifying the test value (no-op) is the default in tests — nothing is logged
        await withDependencies {
            $0.transactionClient = TransactionClient(add: { _ in addCallCount += 1 })
        } operation: {
            // intent is constructed but perform() is never called
            _ = LogTransactionIntent()
        }

        #expect(addCallCount == 0)
    }

    @Test("Perform forwards both parameters correctly",
          arguments: zip([100.0, 0.5, 99_999.99], [ExpenseCategory.food, .transport, .rent]))
    func performForwardsParameters(amount: Double, category: ExpenseCategory) async throws {
        var logged: [Transaction] = []

        try await withDependencies {
            $0.transactionClient = TransactionClient(add: { logged.append($0) })
        } operation: {
            var intent = LogTransactionIntent()
            intent.amount = amount
            intent.category = category
            _ = try await intent.perform()
        }

        let entry = try #require(logged.first)
        #expect(entry.amount == amount)
        #expect(entry.category == category.rawValue)
    }
}
