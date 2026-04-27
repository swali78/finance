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
                Text(err)
                    .font(FFFont.mono(11))
                    .foregroundStyle(Theme.Palette.danger)
                    .tracking(0.8)
            }

            PrimaryButton(
                title: "Execute Entry",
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
            FFTextField(label: "NAME", text: $name)
            FFTextField(label: "EMAIL", text: $email, keyboard: .emailAddress)
            FFTextField(label: "PASSWORD · 8+ CHARS", text: $password, isSecure: true)

            if let err = auth.errorMessage {
                Text(err)
                    .font(FFFont.mono(11))
                    .foregroundStyle(Theme.Palette.danger)
            }

            PrimaryButton(
                title: "Open Ledger",
                isBusy: auth.isBusy,
                isEnabled: !email.isEmpty && password.count >= 8 && !name.isEmpty
            ) {
                Task { await auth.signup(name: name, email: email, password: password) }
            }
        }
    }
}

struct FFTextField: View {
    let label: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var isSecure: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text(label).microLabel()
            Group {
                if isSecure {
                    SecureField("", text: $text)
                } else {
                    TextField("", text: $text)
                        .keyboardType(keyboard)
                        .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                        .autocorrectionDisabled(keyboard == .emailAddress)
                }
            }
            .font(FFFont.ui(17, weight: .regular))
            .foregroundStyle(Theme.Palette.textPrimary)
            .padding(.vertical, Theme.Spacing.m)
            HairlineDivider()
        }
    }
}
