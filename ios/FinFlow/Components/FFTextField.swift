import SwiftUI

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
