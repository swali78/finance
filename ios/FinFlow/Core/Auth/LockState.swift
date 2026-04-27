import Foundation
import SwiftUI
import LocalAuthentication

/// Tracks whether the app is currently locked behind biometrics.
/// The app launches in `isUnlocked == false` and only flips to true after
/// a successful Face ID / Touch ID / passcode evaluation, OR when the user
/// has biometric protection disabled.
@MainActor
@Observable
final class LockState {
    private(set) var isUnlocked = false
    private(set) var lastError: String?

    /// Mark unlocked without auth (used when biometric preference is OFF).
    func markUnlocked() {
        isUnlocked = true
        lastError = nil
    }

    /// Force the app back to a locked state — call when scenePhase moves to .background
    /// or when the user toggles biometric protection on.
    func lock() {
        isUnlocked = false
    }

    /// Evaluates biometrics and falls back to device passcode if biometrics are
    /// unavailable or fail. We never persist any biometric data; we only consume
    /// the success/failure from `LAContext`.
    func authenticate() async {
        let ctx = LAContext()
        ctx.localizedFallbackTitle = "Use Passcode"

        var policyError: NSError?
        let policy: LAPolicy = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &policyError)
            ? .deviceOwnerAuthenticationWithBiometrics
            : .deviceOwnerAuthentication

        // If neither biometrics nor passcode is available, fail open so the user
        // is not permanently locked out.
        var fallbackCheck: NSError?
        guard ctx.canEvaluatePolicy(policy, error: &fallbackCheck) else {
            lastError = fallbackCheck?.localizedDescription ?? "Authentication unavailable on this device."
            isUnlocked = true
            return
        }

        do {
            let ok = try await ctx.evaluatePolicy(policy, localizedReason: "Unlock FinFlow")
            if ok {
                isUnlocked = true
                lastError = nil
            } else {
                lastError = "Authentication failed."
            }
        } catch {
            lastError = error.localizedDescription
        }
    }
}
