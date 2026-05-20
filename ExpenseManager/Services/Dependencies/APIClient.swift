import Dependencies
import Foundation

// MARK: - API Models

nonisolated struct LoginRequest: Encodable {
    let email: String
    let password: String
}

nonisolated struct UserCreateRequest: Encodable {
    let email: String
    let name: String
    let password: String
    let lifestyle_budget: Decimal
    let cycle_start_day: Int
}

nonisolated struct UserResponse: Decodable, Sendable {
    let id: UUID
    let email: String
    let name: String
    let lifestyle_budget: String
    let cycle_start_day: Int
    let created_at: String
    let updated_at: String
}

nonisolated struct LoginResponse: Decodable, Sendable {
    let user: UserResponse
}

// MARK: - Transaction API Models

nonisolated struct TransactionCreateRequest: Encodable, Sendable {
    let amount: Double
    let note: String?
}

nonisolated struct TransactionCreateAPIResponse: Decodable, Sendable {
    let transaction: TransactionResponseDTO
    let budget_snapshot: BudgetSnapshotDTO
}

nonisolated struct TransactionResponseDTO: Decodable, Sendable {
    let id: UUID
    let amount: String
    let note: String?
    let status: String
    let was_aware: Bool?
    let awareness_note: String?
    let created_at: String
}

nonisolated struct BudgetSnapshotDTO: Decodable, Sendable {
    let lifestyle_budget: String
    let total_spent: String
    let remaining_budget: String
    let budget_used_pct: String
}

extension TransactionResponseDTO {
    nonisolated func toDomain() -> Transaction {
        let parsedDate = ISO8601DateFormatter().date(from: created_at) ?? .now
        return Transaction(
            id: id,
            amount: Double(amount) ?? 0,
            note: note,
            status: TransactionStatus(rawValue: status),
            wasAware: was_aware,
            awarenessNote: awareness_note,
            createdAt: parsedDate
        )
    }
}

extension BudgetSnapshotDTO {
    nonisolated func toDomain() -> BudgetSnapshot {
        BudgetSnapshot(
            lifestyleBudget: Decimal(string: lifestyle_budget) ?? 0,
            totalSpent: Decimal(string: total_spent) ?? 0,
            remainingBudget: Decimal(string: remaining_budget) ?? 0,
            budgetUsedPercent: Double(budget_used_pct) ?? 0
        )
    }
}

// MARK: - API Error

enum APIError: Error, Sendable {
    case unauthorized
    case conflict
    case serverError(Int)
    case networkError(Error)
    case decodingError(Error)
}

// MARK: - Client

struct APIClient: Sendable {
    var login: @Sendable (String, String) async throws -> LoginResponse
    var register: @Sendable (UserCreateRequest) async throws -> UserResponse
    var createTransaction: @Sendable (UUID, TransactionCreateRequest) async throws -> TransactionCreateAPIResponse
}

// MARK: - Live Implementation

extension APIClient {
    nonisolated static func live() -> Self {
        let baseURL = AuthConfiguration.baseURL
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()

        return Self(
            login: { email, password in
                let url = baseURL.appending(path: "auth/login")
                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = try encoder.encode(LoginRequest(email: email, password: password))

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw APIError.networkError(URLError(.badServerResponse))
                }

                switch http.statusCode {
                case 200:
                    do {
                        return try decoder.decode(LoginResponse.self, from: data)
                    } catch {
                        throw APIError.decodingError(error)
                    }
                case 401:
                    throw APIError.unauthorized
                default:
                    throw APIError.serverError(http.statusCode)
                }
            },
            register: { body in
                let url = baseURL.appending(path: "users")
                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = try encoder.encode(body)

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw APIError.networkError(URLError(.badServerResponse))
                }

                switch http.statusCode {
                case 201:
                    do {
                        return try decoder.decode(UserResponse.self, from: data)
                    } catch {
                        throw APIError.decodingError(error)
                    }
                case 409:
                    throw APIError.conflict
                default:
                    throw APIError.serverError(http.statusCode)
                }
            },
            createTransaction: { userID, body in
                let url = baseURL.appending(path: "users/\(userID)/transactions")
                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = try encoder.encode(body)

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw APIError.networkError(URLError(.badServerResponse))
                }

                switch http.statusCode {
                case 201:
                    do {
                        return try decoder.decode(TransactionCreateAPIResponse.self, from: data)
                    } catch {
                        throw APIError.decodingError(error)
                    }
                default:
                    throw APIError.serverError(http.statusCode)
                }
            }
        )
    }
}

// MARK: - DependencyKey

private enum APIClientKey: DependencyKey {
    nonisolated static var liveValue: APIClient { .live() }
    nonisolated static var testValue: APIClient {
        APIClient(
            login: unimplemented("APIClient.login"),
            register: unimplemented("APIClient.register"),
            createTransaction: unimplemented("APIClient.createTransaction")
        )
    }
}

extension DependencyValues {
    nonisolated var apiClient: APIClient {
        get { self[APIClientKey.self] }
        set { self[APIClientKey.self] = newValue }
    }
}
