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
    let lifestyleBudget: Decimal
    let cycleStartDay: Int
}

/// PATCH body for `/users/{user_id}`. Only the fields you include are sent;
/// `nil` fields are omitted so the server won't overwrite them.
nonisolated struct UserUpdateRequest: Encodable, Sendable {
    let lifestyleBudget: Decimal?
    let cycleStartDay: Int?

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(lifestyleBudget, forKey: .lifestyleBudget)
        try container.encodeIfPresent(cycleStartDay, forKey: .cycleStartDay)
    }

    private enum CodingKeys: String, CodingKey {
        case lifestyleBudget
        case cycleStartDay
    }
}

nonisolated struct UserResponse: Decodable, Sendable {
    let id: UUID
    let email: String
    let name: String
    let lifestyleBudget: String
    let cycleStartDay: Int
    let createdAt: String
    let updatedAt: String
}

nonisolated struct LoginResponse: Decodable, Sendable {
    let user: UserResponse
}

// MARK: - Transaction API Models

/// Response wrapper for GET /users/{id}/transactions — current cycle only.
nonisolated struct TransactionListResponseDTO: Decodable, Sendable {
    let cycleStartDate: String
    let cycleEndDate: String
    let transactions: [TransactionResponseDTO]
}

nonisolated struct TransactionCreateRequest: Encodable, Sendable {
    let amount: Double
    let note: String?
}

nonisolated struct TransactionCreateAPIResponse: Decodable, Sendable {
    let transaction: TransactionResponseDTO
    let budgetSnapshot: BudgetSnapshotDTO
}

nonisolated struct TransactionResponseDTO: Decodable, Sendable {
    let id: UUID
    let amount: String
    let note: String?
    let status: String
    let wasAware: Bool?
    let awarenessNote: String?
    let createdAt: String
}

nonisolated struct BudgetSnapshotDTO: Decodable, Sendable {
    let lifestyleBudget: String
    let totalSpent: String
    let remainingBudget: String
    let budgetUsedPct: String
}

extension TransactionResponseDTO {
    nonisolated func toDomain() -> Transaction {
        let parsedDate = ISO8601DateFormatter().date(from: createdAt) ?? .now
        return Transaction(
            id: id,
            amount: Double(amount) ?? 0,
            note: note,
            status: TransactionStatus(rawValue: status),
            wasAware: wasAware,
            awarenessNote: awarenessNote,
            createdAt: parsedDate
        )
    }
}

extension BudgetSnapshotDTO {
    nonisolated func toDomain() -> BudgetSnapshot {
        BudgetSnapshot(
            lifestyleBudget: Decimal(string: lifestyleBudget) ?? 0,
            totalSpent: Decimal(string: totalSpent) ?? 0,
            remainingBudget: Decimal(string: remainingBudget) ?? 0,
            budgetUsedPercent: Double(budgetUsedPct) ?? 0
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
    var updateUser: @Sendable (UUID, UserUpdateRequest) async throws -> UserResponse
    var getSummary: @Sendable (UUID) async throws -> SummaryResponse
    var getTransactions: @Sendable (UUID) async throws -> TransactionListResponseDTO
    var createTransaction: @Sendable (UUID, TransactionCreateRequest) async throws -> TransactionCreateAPIResponse
}

// MARK: - Live Implementation

extension APIClient {
    nonisolated static func live() -> Self {
        let baseURL = AuthConfiguration.baseURL
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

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
            updateUser: { userID, body in
                let url = baseURL.appending(path: "users/\(userID)")
                var request = URLRequest(url: url)
                request.httpMethod = "PATCH"
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = try encoder.encode(body)

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw APIError.networkError(URLError(.badServerResponse))
                }

                switch http.statusCode {
                case 200:
                    do {
                        return try decoder.decode(UserResponse.self, from: data)
                    } catch {
                        throw APIError.decodingError(error)
                    }
                default:
                    throw APIError.serverError(http.statusCode)
                }
            },
            getSummary: { userID in
                let url = baseURL.appending(path: "users/\(userID)/summary")
                var request = URLRequest(url: url)
                request.httpMethod = "GET"

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw APIError.networkError(URLError(.badServerResponse))
                }

                switch http.statusCode {
                case 200:
                    do {
                        return try decoder.decode(SummaryResponse.self, from: data)
                    } catch {
                        throw APIError.decodingError(error)
                    }
                default:
                    throw APIError.serverError(http.statusCode)
                }
            },
            getTransactions: { userID in
                let url = baseURL.appending(path: "users/\(userID)/transactions")
                var request = URLRequest(url: url)
                request.httpMethod = "GET"

                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw APIError.networkError(URLError(.badServerResponse))
                }

                switch http.statusCode {
                case 200:
                    do {
                        return try decoder.decode(TransactionListResponseDTO.self, from: data)
                    } catch {
                        throw APIError.decodingError(error)
                    }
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
            updateUser: unimplemented("APIClient.updateUser"),
            getSummary: unimplemented("APIClient.getSummary"),
            getTransactions: unimplemented("APIClient.getTransactions"),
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
