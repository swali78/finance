import Foundation

@MainActor
final class AppEnvironment {
    let apiClient: APIClient
    let authStore: AuthStore
    let dataStore: DataStore
    let lockState: LockState
    let localStore: LocalStore
    let toastManager: ToastManager

    init() {
        self.apiClient = APIClient(baseURL: AppConfig.baseURL)
        self.localStore = LocalStore()
        self.authStore = AuthStore(api: apiClient)
        self.toastManager = ToastManager()
        self.dataStore = DataStore(api: apiClient, local: localStore)
        self.lockState = LockState()
        // Wire toast so DataStore can emit notifications without importing SwiftUI.
        self.dataStore.toast = toastManager
    }
}
