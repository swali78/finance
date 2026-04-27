import SwiftUI

@main
struct FinFlowApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    let appEnvironment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            if appEnvironment.authStore.isAuthenticated {
                TabBarView()
                    .environment(appEnvironment.authStore)
                    .environment(appEnvironment.dataStore)
            } else {
                AuthShellView()
                    .environment(appEnvironment.authStore)
                    .environment(appEnvironment.dataStore)
            }
        }
    }
}

class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        return true
    }
}
