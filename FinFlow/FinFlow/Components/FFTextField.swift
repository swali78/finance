import SwiftUI

struct FFTextField: View {
    let label: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text(label).microLabel()
            TextField("", text: $text)
                .font(FFFont.ui(17))
                .foregroundStyle(Theme.Palette.textPrimary)
            HairlineDivider()
        }
    }
}
