import SwiftUI

struct AuthShellView: View {
    @Environment(AuthStore.self) private var auth
    @State private var mode: Mode = .login

    enum Mode { case login, signup }

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Text("FINFLOW")
                        .font(FFFont.mono(12, weight: .semibold))
                        .tracking(3.2)
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Spacer()
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.vertical, Theme.Spacing.m)
                HairlineDivider()

                Spacer()

                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Text(mode == .login ? "WELCOME BACK" : "CREATE ACCOUNT")
                            .microLabel()
                        Text(mode == .login ? "Sign In" : "Start Tracking")
                            .font(FFFont.display(40))
                            .foregroundStyle(Theme.Palette.textPrimary)
                    }

                    if mode == .login {
                        LoginView()
                    } else {
                        SignupView()
                    }

                    HStack {
                        Spacer()
                        Button {
                            withAnimation { mode = mode == .login ? .signup : .login }
                        } label: {
                            Text(mode == .login ? "CREATE ACCOUNT" : "HAVE AN ACCOUNT · SIGN IN")
                                .microLabel()
                                .foregroundStyle(Theme.Palette.textPrimary)
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }
                }
                .padding(.horizontal, Theme.Spacing.xl)

                Spacer()
            }
        }
    }
}
