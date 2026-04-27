import SwiftUI

struct AccountPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    @Binding var selectedAccountId: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Palette.background.ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack {
                        Text("SELECT ACCOUNT").microLabel()
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .foregroundStyle(Theme.Palette.textPrimary)
                        }
                    }
                    .padding(Theme.Spacing.l)
                    HairlineDivider()

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(store.accounts) { account in
                                Button {
                                    selectedAccountId = account.id
                                    dismiss()
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(account.name)
                                                .font(FFFont.ui(14, weight: .semibold))
                                                .foregroundStyle(Theme.Palette.textPrimary)
                                            Text(account.type.rawValue.uppercased())
                                                .font(FFFont.mono(10))
                                                .foregroundStyle(Theme.Palette.textMuted)
                                                .tracking(1.0)
                                        }
                                        Spacer()
                                        if selectedAccountId == account.id {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundStyle(Theme.Palette.textPrimary)
                                        }
                                    }
                                    .padding(.horizontal, Theme.Spacing.l)
                                    .padding(.vertical, Theme.Spacing.m)
                                }
                                .buttonStyle(.plain)
                                HairlineDivider()
                            }
                        }
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
