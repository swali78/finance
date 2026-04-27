import Foundation
import SwiftUI

@MainActor
@Observable
final class AuthStore {
    enum State {
        case unauthenticated
        case authenticated(UserProfile)
    }

    private(set) var state: State = .unauthenticated
    private(set) var isBusy = false
    var errorMessage: String?

    private let api: APIClient

    init(api: APIClient) {
        self.api = api
        Task { await self.bootstrap() }
    }

    var isAuthenticated: Bool {
        if case .authenticated = state { return true }
        return false
    }

    var currentUser: UserProfile? {
        if case let .authenticated(u) = state { return u }
        return nil
    }

    func bootstrap() async {
        guard KeychainStore.loadToken() != nil else { return }
        do {
            let res: AuthMeResponse = try await api.get("/auth/me")
            state = .authenticated(res.user)
        } catch {
            await api.setToken(nil)
            state = .unauthenticated
        }
    }

    func login(email: String, password: String) async {
        isBusy = true; errorMessage = nil
        defer { isBusy = false }
        do {
            let res: AuthResponse = try await api.post("/auth/login", body: LoginBody(email: email, password: password))
            await api.setToken(res.token)
            state = .authenticated(res.user)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func signup(name: String, email: String, password: String) async {
        isBusy = true; errorMessage = nil
        defer { isBusy = false }
        do {
            let res: AuthResponse = try await api.post("/auth/signup", body: SignupBody(name: name, email: email, password: password))
            await api.setToken(res.token)
            state = .authenticated(res.user)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    func loginDemo() {
        let demoUser = UserProfile(
            id: "demo",
            email: "demo@finflow.app",
            name: "Demo User",
            baseCurrency: "USD",
            taxJurisdiction: "US",
            preferences: UserProfile.Preferences(
                biometricEnabled: false,
                hapticsEnabled: true,
                refreshIntervalMinutes: 15,
                darkModeEnabled: true,
                notificationsEnabled: false
            )
        )
        Money.activeCurrency = demoUser.baseCurrency
        state = .authenticated(demoUser)
    }

    func logout() async {
        await api.setToken(nil)
        state = .unauthenticated
    }

    func refreshProfile() async {
        do {
            let res: AuthMeResponse = try await api.get("/auth/me")
            state = .authenticated(res.user)
        } catch {
            // ignore — may be offline
        }
    }

    func updateProfile(_ body: UpdateProfileBody) async {
        if case .authenticated(var user) = state, user.id == "demo" {
            if let name = body.name { user.name = name }
            if let currency = body.baseCurrency { user.baseCurrency = currency; Money.activeCurrency = currency }
            if let tax = body.taxJurisdiction { user.taxJurisdiction = tax }
            if let prefs = body.preferences { user.preferences = prefs }
            state = .authenticated(user)
            return
        }
        do {
            let res: AuthMeResponse = try await api.patch("/auth/me", body: body)
            state = .authenticated(res.user)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

struct LoginBody: Encodable {
    let email: String
    let password: String
}

struct SignupBody: Encodable {
    let name: String
    let email: String
    let password: String
}

struct UpdateProfileBody: Encodable {
    let name: String?
    let baseCurrency: String?
    let taxJurisdiction: String?
    let preferences: UserProfile.Preferences?
}

struct AuthResponse: Decodable {
    let token: String
    let user: UserProfile
}

struct AuthMeResponse: Decodable {
    let user: UserProfile
}
