import Foundation

// MARK: - Summary API Response Models

nonisolated struct SummaryResponse: Decodable, Sendable {
    let cycle: CycleSummaryDTO
    let budget: BudgetSummaryDTO
    let awareness: AwarenessSummaryDTO
}

nonisolated struct CycleSummaryDTO: Decodable, Sendable {
    let startDate: String
    let endDate: String
}

nonisolated struct BudgetSummaryDTO: Decodable, Sendable {
    let lifestyleBudget: String
    let totalSpent: String
    let remainingBudget: String
    let budgetUsedPct: String
}

nonisolated struct AwarenessSummaryDTO: Decodable, Sendable {
    let totalTransactions: Int
    let totalOverBudget: Int
    let totalAware: Int
    let totalUnaware: Int
    let totalPending: Int
}

// MARK: - Domain Conversion

extension BudgetSummaryDTO {
    /// Lifestyle budget as `Decimal` for logic comparisons (e.g. checking if it's 0).
    nonisolated var lifestyleBudgetDecimal: Decimal {
        Decimal(string: lifestyleBudget) ?? 0
    }
}

extension SummaryResponse {
    nonisolated func toDomain() -> BudgetSnapshot {
        let isoStrategy = Date.ISO8601FormatStyle().year().month().day()
        let start = (try? Date(cycle.startDate, strategy: isoStrategy)) ?? .now
        let end = (try? Date(cycle.endDate, strategy: isoStrategy)) ?? .now
        return BudgetSnapshot(
            lifestyleBudget: Decimal(string: budget.lifestyleBudget) ?? 0,
            totalSpent: Decimal(string: budget.totalSpent) ?? 0,
            remainingBudget: Decimal(string: budget.remainingBudget) ?? 0,
            budgetUsedPercent: Double(budget.budgetUsedPct) ?? 0,
            cycleStart: start,
            cycleEnd: end
        )
    }
}
