import Foundation

final class AppEnvironment {
    let apiClient: APIClient
    let authStore: AuthStore
    let dataStore: DataStore

    init() {
        // For development, connect to localhost:4000. In production, change to API server domain.
        let baseURL = URL(string: "http://localhost:4000")!
        self.apiClient = APIClient(baseURL: baseURL)
        self.authStore = AuthStore(api: apiClient)
        self.dataStore = DataStore(api: apiClient)
    }
}
