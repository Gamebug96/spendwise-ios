import Foundation

nonisolated struct BudgetSnapshot: Sendable {
    let lifestyleBudget: Decimal
    let totalSpent: Decimal
    let remainingBudget: Decimal
    let budgetUsedPercent: Double
    let cycleStart: Date
    let cycleEnd: Date
}
