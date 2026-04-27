import SwiftUI

struct PrimaryButton: View {
    let title: String
    var isBusy: Bool = false
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Rectangle()
                    .fill(isEnabled ? Color.white : Color.white.opacity(0.2))
                HStack(spacing: Theme.Spacing.s) {
                    if isBusy {
                        ProgressView().progressViewStyle(.circular).tint(.black)
                    }
                    Text(title)
                        .font(FFFont.mono(13, weight: .semibold))
                        .tracking(2.0)
                        .textCase(.uppercase)
                        .foregroundStyle(isEnabled ? Color.black : Color.black.opacity(0.6))
                }
            }
            .frame(height: 56)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled || isBusy)
    }
}

struct GhostButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(FFFont.mono(12, weight: .semibold))
                .tracking(1.8)
                .textCase(.uppercase)
                .foregroundStyle(Theme.Palette.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .overlay(
                    Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }
}
