import SwiftUI

struct LoginView: View {
    @Environment(AuthStore.self) private var auth
    @State private var email: String = ""
    @State private var password: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            FFTextField(label: "EMAIL", text: $email, keyboard: .emailAddress)
            FFTextField(label: "PASSWORD", text: $password, isSecure: true)

            if let err = auth.errorMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.Palette.danger)
                    Text(err)
                        .font(FFFont.mono(11))
                        .foregroundStyle(Theme.Palette.danger)
                        .tracking(0.8)
                }
            }

            PrimaryButton(
                title: "Sign In",
                isBusy: auth.isBusy,
                isEnabled: !email.isEmpty && !password.isEmpty
            ) {
                Task { await auth.login(email: email, password: password) }
            }
        }
    }
}

struct SignupView: View {
    @Environment(AuthStore.self) private var auth
    @State private var name: String = ""
    @State private var email: String = ""
    @State private var password: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            FFTextField(label: "FULL NAME", text: $name)
            FFTextField(label: "EMAIL", text: $email, keyboard: .emailAddress)
            FFTextField(label: "PASSWORD · 8+ CHARS", text: $password, isSecure: true)

            if let err = auth.errorMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.Palette.danger)
                    Text(err)
                        .font(FFFont.mono(11))
                        .foregroundStyle(Theme.Palette.danger)
                }
            }

            PrimaryButton(
                title: "Get Started",
                isBusy: auth.isBusy,
                isEnabled: !email.isEmpty && password.count >= 8 && !name.isEmpty
            ) {
                Task { await auth.signup(name: name, email: email, password: password) }
            }
        }
    }
}
