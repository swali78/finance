import SwiftUI
import LocalAuthentication

struct BiometricLockView: View {
    @Environment(LockState.self) private var lock
    @State private var hasAttempted = false

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: Theme.Spacing.xl) {
                Spacer()

                Image(systemName: biometricSymbol)
                    .font(.system(size: 56, weight: .light))
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .accessibilityLabel("Biometric lock")

                VStack(spacing: Theme.Spacing.s) {
                    Text("FINFLOW · LOCKED")
                        .font(FFFont.mono(11, weight: .semibold))
                        .tracking(3.0)
                        .foregroundStyle(Theme.Palette.textMuted)
                    Text("Unlock FinFlow")
                        .font(FFFont.display(28))
                        .foregroundStyle(Theme.Palette.textPrimary)
                }

                if let err = lock.lastError {
                    Text(err.uppercased())
                        .font(FFFont.mono(10))
                        .tracking(1.0)
                        .foregroundStyle(Theme.Palette.danger)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Theme.Spacing.xl)
                }

                Spacer()

                PrimaryButton(
                    title: hasAttempted ? "Try Again" : "Unlock",
                    isBusy: false,
                    isEnabled: true
                ) {
                    Task {
                        hasAttempted = true
                        await lock.authenticate()
                    }
                }
                .padding(.horizontal, Theme.Spacing.l)

                Text("USES FACE ID · TOUCH ID · OR DEVICE PASSCODE")
                    .font(FFFont.mono(9))
                    .tracking(1.5)
                    .foregroundStyle(Theme.Palette.textDim)
                    .padding(.bottom, Theme.Spacing.xl)
            }
        }
        .task {
            // Auto-prompt on appear once so the user doesn't have to tap to start.
            if !hasAttempted {
                hasAttempted = true
                await lock.authenticate()
            }
        }
    }

    private var biometricSymbol: String {
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
            return "lock.fill"
        }
        switch ctx.biometryType {
        case .faceID:    return "faceid"
        case .touchID:   return "touchid"
        case .opticID:   return "opticid"
        default:         return "lock.fill"
        }
    }
}
