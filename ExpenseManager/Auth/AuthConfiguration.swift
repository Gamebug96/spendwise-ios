import Foundation

nonisolated enum AuthConfiguration {
    static let email = "gamebug01@gmail.com"
    static let password = "Test$1234"
    static let displayName = "Test User"
    static let lifestyleBudget = Decimal(12_000)
    static let cycleStartDay = 1
    static let baseURL = URL(string: "http://192.168.1.46:8000")!
}
