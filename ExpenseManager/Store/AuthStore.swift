import Dependencies
import Foundation
import Observation

@MainActor
@Observable
final class AuthStore {
    enum Phase: Sendable {
        case loading
        case authenticated(userID: UUID)
        case failed(Error)
    }

    private(set) var phase: Phase = .loading
    private var isResolving = false

    @ObservationIgnored @Dependency(\.apiClient) private var apiClient
    @ObservationIgnored @Dependency(\.keychainClient) private var keychainClient

    nonisolated init() {}

    func resolve() async {
        guard !isResolving else { return }
        isResolving = true
        defer { isResolving = false }

        phase = .loading

        // 1. Check Keychain for cached user_id
        if let cachedID = keychainClient.readUserID() {
            phase = .authenticated(userID: cachedID)
            return
        }

        // 2. Attempt login with test credentials
        do {
            let response = try await apiClient.login(
                AuthConfiguration.email,
                AuthConfiguration.password
            )
            let userID = response.user.id
            _ = keychainClient.saveUserID(userID)
            phase = .authenticated(userID: userID)
            return
        } catch let error as APIError {
            // Only fall through to register on .unauthorized
            guard case .unauthorized = error else {
                phase = .failed(error)
                return
            }
        } catch {
            phase = .failed(error)
            return
        }

        // 3. User doesn't exist — register
        do {
            let newUser = try await apiClient.register(
                UserCreateRequest(
                    email: AuthConfiguration.email,
                    name: AuthConfiguration.displayName,
                    password: AuthConfiguration.password,
                    lifestyle_budget: AuthConfiguration.lifestyleBudget,
                    cycle_start_day: AuthConfiguration.cycleStartDay
                )
            )
            _ = keychainClient.saveUserID(newUser.id)
            phase = .authenticated(userID: newUser.id)
        } catch {
            phase = .failed(error)
        }
    }

    func signOut() {
        keychainClient.deleteUserID()
        phase = .loading
    }
}
