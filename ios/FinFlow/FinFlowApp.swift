import SwiftUI

@main
struct FinFlowApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.scenePhase) private var scenePhase

    let appEnvironment = AppEnvironment()

    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .top) {
                RootView()
                    .environment(appEnvironment.authStore)
                    .environment(appEnvironment.dataStore)
                    .environment(appEnvironment.lockState)
                    .environment(appEnvironment.toastManager)
                ToastHostView()
                    .environment(appEnvironment.toastManager)
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            handleScenePhase(newPhase)
        }
    }

    private func handleScenePhase(_ phase: ScenePhase) {
        let prefersBiometric = appEnvironment.authStore.currentUser?.preferences.biometricEnabled ?? false
        switch phase {
        case .background:
            // Re-lock so the next foreground requires re-auth.
            if prefersBiometric { appEnvironment.lockState.lock() }
        case .active:
            // If biometrics are off, ensure the app is unlocked — covers the case
            // where the user just disabled the toggle and we should drop the gate.
            if !prefersBiometric { appEnvironment.lockState.markUnlocked() }
        default:
            break
        }
    }
}

/// Routes between auth → biometric gate → main UI.
/// Biometric gate is only applied when:
///   - the user is authenticated, AND
///   - their `preferences.biometricEnabled == true`.
private struct RootView: View {
    @Environment(AuthStore.self) private var auth
    @Environment(LockState.self) private var lock

    var body: some View {
        Group {
            if auth.isAuthenticated {
                if requiresBiometric && !lock.isUnlocked {
                    BiometricLockView()
                        .transition(.opacity)
                } else {
                    TabBarView()
                        .transition(.opacity)
                }
            } else {
                AuthShellView()
            }
        }
        .animation(.easeInOut(duration: 0.25), value: lock.isUnlocked)
        .animation(.easeInOut(duration: 0.25), value: auth.isAuthenticated)
        .task(id: auth.isAuthenticated) {
            // When the user signs in, decide whether to gate.
            if auth.isAuthenticated && !requiresBiometric {
                lock.markUnlocked()
            }
        }
    }

    private var requiresBiometric: Bool {
        auth.currentUser?.preferences.biometricEnabled ?? false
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
