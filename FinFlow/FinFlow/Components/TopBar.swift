import SwiftUI

struct TopBar: View {
    enum Leading { case menu, close(() -> Void) }
    let leading: Leading
    let title: String
    var trailing: AnyView? = nil

    var body: some View {
        HStack {
            switch leading {
            case .menu:
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: 18))
                    .foregroundStyle(Theme.Palette.textPrimary)
            case .close(let action):
                Button(action: action) {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(Theme.Palette.textPrimary)
                }
                .buttonStyle(.plain)
            }
            Spacer()
            Text(title)
                .font(FFFont.mono(11, weight: .semibold))
                .tracking(3.0)
                .foregroundStyle(Theme.Palette.textPrimary)
            Spacer()
            if let trailing {
                trailing
            } else {
                Circle()
                    .stroke(Theme.Palette.hairline, lineWidth: 0.5)
                    .frame(width: 24, height: 24)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.Palette.textMuted)
                    )
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.vertical, Theme.Spacing.m)
    }
}
