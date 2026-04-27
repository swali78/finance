import SwiftUI

struct TagPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    @Binding var selectedTags: Set<String>

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Palette.background.ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack {
                        Text("SELECT TAGS").microLabel()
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
                            ForEach(store.tags) { tag in
                                Button {
                                    if selectedTags.contains(tag.id) {
                                        selectedTags.remove(tag.id)
                                    } else {
                                        selectedTags.insert(tag.id)
                                    }
                                } label: {
                                    HStack {
                                        Text(tag.name)
                                            .font(FFFont.ui(14, weight: .semibold))
                                            .foregroundStyle(Theme.Palette.textPrimary)
                                        Spacer()
                                        if selectedTags.contains(tag.id) {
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

                    HairlineDivider()
                    PrimaryButton(title: "Done", isBusy: false, isEnabled: true) {
                        dismiss()
                    }
                    .padding(Theme.Spacing.l)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
