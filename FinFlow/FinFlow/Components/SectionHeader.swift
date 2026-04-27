import SwiftUI

struct SectionHeader: View {
    let title: String
    var action: (label: String, onTap: () -> Void)? = nil

    var body: some View {
        HStack {
            Text(title).sectionTitle()
            Spacer()
            if let action {
                Button(action: action.onTap) {
                    Text(action.label).microLabel()
                        .foregroundStyle(Theme.Palette.textPrimary)
                }
            }
        }
    }
}
