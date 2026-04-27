import SwiftUI

struct AuthShellView: View {
    @Environment(AuthStore.self) private var auth
    @Environment(DataStore.self) private var store
    @State private var mode: Mode = .login
    @State private var appeared = false

    enum Mode { case login, signup }

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()

            dotGrid.ignoresSafeArea()

            VStack(spacing: 0) {
                brandBar
                HairlineDivider()

                Spacer()

                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        modeSwitcher
                            .padding(.bottom, Theme.Spacing.s)

                        Text(mode == .login ? "Welcome." : "Start Here.")
                            .font(FFFont.display(48))
                            .foregroundStyle(Theme.Palette.textPrimary)

                        Text(mode == .login
                             ? "Access your financial ledger."
                             : "Build your financial future.")
                            .font(FFFont.mono(11))
                            .foregroundStyle(Theme.Palette.textMuted)
                            .tracking(0.8)
                    }

                    if mode == .login {
                        LoginView()
                    } else {
                        SignupView()
                    }

                    HStack {
                        Spacer()
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                mode = mode == .login ? .signup : .login
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text(mode == .login
                                     ? "NEW HERE? CREATE ACCOUNT"
                                     : "HAVE AN ACCOUNT? SIGN IN")
                                    .font(FFFont.mono(10, weight: .semibold))
                                    .tracking(1.2)
                                    .foregroundStyle(Theme.Palette.accent)
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(Theme.Palette.accent)
                            }
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }
                }
                .padding(.horizontal, Theme.Spacing.xl)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 24)

                Spacer()

                Button {
                    store.seedDemo()
                    auth.loginDemo()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 9))
                        Text("ENTER DEMO MODE")
                            .font(FFFont.mono(10, weight: .semibold))
                            .tracking(1.6)
                    }
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .background(Theme.Palette.surfaceHi)
                    .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.bottom, Theme.Spacing.m)

                securityBadge
                    .padding(.bottom, Theme.Spacing.xl)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.45).delay(0.1)) {
                appeared = true
            }
        }
    }

    private var brandBar: some View {
        HStack(alignment: .center) {
            cornerMark
            Spacer()
            VStack(spacing: 3) {
                Text("FINFLOW")
                    .font(FFFont.mono(12, weight: .semibold))
                    .tracking(3.6)
                    .foregroundStyle(Theme.Palette.textPrimary)
                Text("PERSONAL FINANCE OS")
                    .font(FFFont.mono(8))
                    .tracking(2.0)
                    .foregroundStyle(Theme.Palette.textDim)
            }
            Spacer()
            Text("v1.0")
                .font(FFFont.mono(9))
                .tracking(1.0)
                .foregroundStyle(Theme.Palette.textDim)
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.vertical, Theme.Spacing.m)
    }

    private var cornerMark: some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Theme.Palette.accent)
                .frame(width: 12, height: 1.5)
                .offset(y: 0)
            Rectangle()
                .fill(Theme.Palette.accent)
                .frame(width: 1.5, height: 12)
                .offset(x: 0)
        }
        .frame(width: 14, height: 14)
    }

    private var modeSwitcher: some View {
        HStack(spacing: 0) {
            modeTab(.login, "SIGN IN")
            modeTab(.signup, "CREATE")
        }
        .overlay(
            Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5)
        )
    }

    private func modeTab(_ m: Mode, _ label: String) -> some View {
        let isSelected = mode == m
        return Button {
            withAnimation(.spring(response: 0.3)) { mode = m }
        } label: {
            Text(label)
                .font(FFFont.mono(10, weight: .semibold))
                .tracking(1.8)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(isSelected ? Color.white : Color.clear)
                .foregroundStyle(isSelected ? Color.black : Theme.Palette.textMuted)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3), value: mode)
    }

    private var securityBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: "lock.fill")
                .font(.system(size: 9))
                .foregroundStyle(Theme.Palette.textDim)
            Text("256-BIT ENCRYPTED · SECURE SESSION")
                .font(FFFont.mono(9))
                .tracking(1.2)
                .foregroundStyle(Theme.Palette.textDim)
        }
    }

    private var dotGrid: some View {
        Canvas { ctx, size in
            let spacing: CGFloat = 26
            for x in stride(from: 0, to: size.width, by: spacing) {
                for y in stride(from: 0, to: size.height, by: spacing) {
                    let rect = CGRect(x: x - 0.5, y: y - 0.5, width: 1, height: 1)
                    ctx.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.05)))
                }
            }
        }
    }
}
