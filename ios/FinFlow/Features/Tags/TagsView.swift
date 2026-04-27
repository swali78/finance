import SwiftUI

struct TagsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    @State private var editing: Tag?
    @State private var creating = false

    private let colorOptions = ["#4A90D9", "#34C759", "#FF9500", "#FF3B30", "#AF52DE", "#5856D6", "#FF2D55", "#00C7BE", "#FFD60A", "#8E8E93"]

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                    }
                    Spacer()
                    Text("TAGS").font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
                    Spacer()
                    Button { creating = true } label: {
                        Image(systemName: "plus").foregroundStyle(Theme.Palette.textPrimary)
                    }
                }
                .padding(Theme.Spacing.l)
                HairlineDivider()

                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.tags) { tag in
                            Button { editing = tag } label: {
                                tagRow(tag)
                            }
                            .buttonStyle(.plain)
                            HairlineDivider()
                        }

                        if store.tags.isEmpty {
                            Text("NO TAGS").microLabel()
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, Theme.Spacing.xxl)
                        }
                    }
                }
            }
        }
        .task {
            await store.refreshTags()
        }
        .sheet(item: $editing) { tag in
            EditTagSheet(tag: tag, colorOptions: colorOptions)
        }
        .sheet(isPresented: $creating) {
            EditTagSheet(tag: nil, colorOptions: colorOptions)
        }
    }

    private func tagRow(_ tag: Tag) -> some View {
        HStack(alignment: .center, spacing: Theme.Spacing.m) {
            Circle()
                .fill(Color(hex: tag.color) ?? Theme.Palette.surfaceHi)
                .frame(width: 12, height: 12)

            Text(tag.name.uppercased())
                .font(FFFont.ui(14, weight: .semibold))
                .tracking(0.4)
                .foregroundStyle(Theme.Palette.textPrimary)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundStyle(Theme.Palette.textMuted)
        }
        .padding(Theme.Spacing.l)
    }
}

struct EditTagSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    let tag: Tag?
    let colorOptions: [String]

    @State private var name = ""
    @State private var color = "#4A90D9"
    @State private var isBusy = false
    @State private var errorMessage: String?
    @State private var showDeleteConfirm = false

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                    }
                    Spacer()
                    Text(tag == nil ? "NEW TAG" : "EDIT TAG")
                        .font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
                    Spacer()
                    if tag != nil {
                        Button { showDeleteConfirm = true } label: {
                            Image(systemName: "trash").foregroundStyle(Theme.Palette.danger)
                        }
                    } else {
                        Image(systemName: "xmark").opacity(0)
                    }
                }
                .padding(Theme.Spacing.l)
                HairlineDivider()

                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text("COLOR").microLabel()
                    HStack(spacing: 12) {
                        ForEach(colorOptions, id: \.self) { colorOption in
                            Button {
                                color = colorOption
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(Color(hex: colorOption) ?? Theme.Palette.surfaceHi)
                                        .frame(width: 32, height: 32)
                                    if color == colorOption {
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
                .padding(.horizontal, Theme.Spacing.l)

                FFTextField(label: "NAME", text: $name)
                    .padding(.horizontal, Theme.Spacing.l)

                if let errorMessage {
                    Text(errorMessage).font(FFFont.mono(11)).foregroundStyle(Theme.Palette.danger)
                        .padding(.horizontal, Theme.Spacing.l)
                }

                Spacer()

                PrimaryButton(
                    title: "Save",
                    isBusy: isBusy,
                    isEnabled: !name.isEmpty
                ) { Task { await save() } }
                .padding(Theme.Spacing.l)
            }
        }
        .onAppear {
            if let t = tag {
                name = t.name
                color = t.color
            }
        }
        .alert("Delete Tag?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { Task { await delete() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
    }

    private func save() async {
        isBusy = true; defer { isBusy = false }
        do {
            try await store.saveTag(name: name, color: color, existingId: tag?.id)
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }

    private func delete() async {
        guard let id = tag?.id else { return }
        isBusy = true; defer { isBusy = false }
        do {
            try await store.deleteTag(id: id)
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }
}