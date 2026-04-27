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
                            Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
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
                                    HStack(spacing: Theme.Spacing.m) {
                                        ZStack {
                                            Circle()
                                                .fill(Color(hex: account.color) ?? Theme.Palette.surfaceHi)
                                                .frame(width: 36, height: 36)
                                            Image(systemName: account.icon)
                                                .font(.system(size: 14))
                                                .foregroundStyle(.white)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(account.name.uppercased())
                                                .font(FFFont.ui(13, weight: .semibold))
                                                .foregroundStyle(Theme.Palette.textPrimary)
                                            Text(account.type.rawValue.capitalized)
                                                .font(FFFont.mono(10))
                                                .foregroundStyle(Theme.Palette.textMuted)
                                        }
                                        Spacer()
                                        if selectedAccountId == account.id {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundStyle(Theme.Palette.textPrimary)
                                        }
                                    }
                                    .padding(Theme.Spacing.l)
                                }
                                .buttonStyle(.plain)
                                HairlineDivider()
                            }

                            if store.accounts.isEmpty {
                                Text("NO ACCOUNTS").microLabel()
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, Theme.Spacing.xxl)
                            }
                        }
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

struct TagPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    @Binding var selectedTags: Set<String>
    @State private var newTagName = ""
    @State private var showingNewTag = false
    @State private var newTagColor = "#4A90D9"

    private let colorOptions = ["#4A90D9", "#34C759", "#FF9500", "#FF3B30", "#AF52DE", "#5856D6", "#FF2D55", "#00C7BE"]

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Palette.background.ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack {
                        Text("SELECT TAGS").microLabel()
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                        }
                    }
                    .padding(Theme.Spacing.l)
                    HairlineDivider()

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            if !store.tags.isEmpty {
                                ForEach(store.tags) { tag in
                                    Button {
                                        toggleTag(tag.id)
                                    } label: {
                                        HStack(spacing: Theme.Spacing.m) {
                                            Circle()
                                                .fill(Color(hex: tag.color) ?? Theme.Palette.surfaceHi)
                                                .frame(width: 12, height: 12)

                                            Text(tag.name.uppercased())
                                                .font(FFFont.ui(13, weight: .semibold))
                                                .foregroundStyle(Theme.Palette.textPrimary)

                                            Spacer()

                                            if selectedTags.contains(tag.id) {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 12, weight: .bold))
                                                    .foregroundStyle(Theme.Palette.textPrimary)
                                            }
                                        }
                                        .padding(Theme.Spacing.l)
                                    }
                                    .buttonStyle(.plain)
                                    HairlineDivider()
                                }
                            } else {
                                Text("NO TAGS").microLabel()
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, Theme.Spacing.xl)
                            }

                            HairlineDivider()
                                .padding(.top, Theme.Spacing.m)

                            Button {
                                showingNewTag = true
                            } label: {
                                HStack {
                                    Image(systemName: "plus")
                                        .font(.system(size: 14))
                                    Text("CREATE NEW TAG")
                                        .font(FFFont.mono(10, weight: .semibold))
                                        .tracking(1.0)
                                }
                                .foregroundStyle(Theme.Palette.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(Theme.Spacing.l)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if showingNewTag {
                    newTagOverlay
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var newTagOverlay: some View {
        ZStack {
            Color.black.opacity(0.8)
                .ignoresSafeArea()
                .onTapGesture { showingNewTag = false }

            VStack(spacing: Theme.Spacing.l) {
                Text("NEW TAG")
                    .font(FFFont.mono(11, weight: .semibold))
                    .tracking(3.0)
                    .foregroundStyle(Theme.Palette.textPrimary)

                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text("COLOR").microLabel()
                    HStack(spacing: 12) {
                        ForEach(colorOptions, id: \.self) { colorOption in
                            Button {
                                newTagColor = colorOption
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(Color(hex: colorOption) ?? Theme.Palette.surfaceHi)
                                        .frame(width: 32, height: 32)
                                    if newTagColor == colorOption {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                FFTextField(label: "NAME", text: $newTagName)

                PrimaryButton(
                    title: "Create",
                    isBusy: false,
                    isEnabled: !newTagName.isEmpty
                ) {
                    Task {
                        try? await store.saveTag(name: newTagName, color: newTagColor, existingId: nil)
                        showingNewTag = false
                        newTagName = ""
                    }
                }
            }
            .padding(Theme.Spacing.l)
            .background(Theme.Palette.surface)
            .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
            .padding(Theme.Spacing.l)
        }
    }

    private func toggleTag(_ id: String) {
        if selectedTags.contains(id) {
            selectedTags.remove(id)
        } else {
            selectedTags.insert(id)
        }
    }
}