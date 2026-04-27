import SwiftUI

struct CategoryChip: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(FFFont.mono(11, weight: .semibold))
                .tracking(1.4)
                .textCase(.uppercase)
                .foregroundStyle(selected ? Color.black : Theme.Palette.textPrimary)
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.vertical, 10)
                .background(selected ? Color.white : Color.clear)
                .overlay(
                    Rectangle()
                        .stroke(selected ? Color.white : Theme.Palette.hairline, lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }
}
