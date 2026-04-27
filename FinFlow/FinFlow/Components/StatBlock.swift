import SwiftUI

struct StatBlock: View {
    enum Alignment { case leading, center }

    let label: String
    let value: String
    var trailing: String? = nil
    var alignment: Alignment = .leading
    var valueSize: CGFloat = 28
    var valueWeight: Font.Weight = .regular

    var body: some View {
        VStack(alignment: alignment == .leading ? .leading : .center, spacing: Theme.Spacing.s) {
            Text(label)
                .microLabel()
            Text(value)
                .font(FFFont.display(valueSize, weight: valueWeight))
                .foregroundStyle(Theme.Palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let trailing {
                Text(trailing)
                    .font(FFFont.mono(11))
                    .foregroundStyle(Theme.Palette.textMuted)
            }
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .center)
    }
}
