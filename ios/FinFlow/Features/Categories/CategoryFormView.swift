import SwiftUI

/// Reusable create/edit form for a Category.
/// On successful create, `onCreated` receives the new category so callers
/// (e.g. AddTransactionView) can auto-select it.
struct CategoryFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store

    /// nil → create mode, non-nil → edit existing.
    let editing: Category?
    /// Optional default kind when creating from a context that already knows the type.
    let defaultKind: TransactionType
    var onCreated: ((Category) -> Void)? = nil

    @State private var name: String = ""
    @State private var kind: TransactionType = .expense
    @State private var icon: String = "tag.fill"
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(
        editing: Category? = nil,
        defaultKind: TransactionType = .expense,
        onCreated: ((Category) -> Void)? = nil
    ) {
        self.editing = editing
        self.defaultKind = defaultKind
        self.onCreated = onCreated
    }

    private var isEditing: Bool { editing != nil }
    private var isSystemImmutable: Bool { editing?.isSystem == true }

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                HairlineDivider()

                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                        nameSection
                        typeSection
                        iconSection

                        if isSystemImmutable {
                            Text("SYSTEM CATEGORY · CANNOT BE MODIFIED")
                                .microLabel()
                                .foregroundStyle(Theme.Palette.textMuted)
                                .padding(.top, Theme.Spacing.s)
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(FFFont.mono(11))
                                .foregroundStyle(Theme.Palette.danger)
                        }
                    }
                    .padding(Theme.Spacing.l)
                }

                PrimaryButton(
                    title: isEditing ? "Save Changes" : "Create Category",
                    isBusy: isSaving,
                    isEnabled: canSubmit
                ) { Task { await save() } }
                    .padding(Theme.Spacing.l)
            }
        }
        .task {
            if let e = editing {
                name = e.name
                kind = e.kind
                icon = e.icon
            } else {
                kind = defaultKind
            }
        }
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
            }
            Spacer()
            Text(isEditing ? "EDIT CATEGORY" : "NEW CATEGORY")
                .font(FFFont.mono(11, weight: .semibold))
                .tracking(3.0)
                .foregroundStyle(Theme.Palette.textPrimary)
            Spacer()
            // Symmetric spacer for layout balance
            Image(systemName: "xmark").foregroundStyle(.clear)
        }
        .padding(Theme.Spacing.l)
    }

    private var nameSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("NAME").microLabel()
            TextField("e.g. Coffee", text: $name)
                .font(FFFont.ui(16))
                .foregroundStyle(Theme.Palette.textPrimary)
                .disabled(isSystemImmutable)
            HairlineDivider()
        }
    }

    private var typeSection: some View {
        HStack {
            Text("TYPE").microLabel()
            Spacer()
            CategoryChip(label: "EXPENSE", selected: kind == .expense) {
                if !isEditing { kind = .expense }
            }
            CategoryChip(label: "INCOME", selected: kind == .income) {
                if !isEditing { kind = .income }
            }
        }
        .opacity(isEditing ? 0.5 : 1)
        .disabled(isEditing) // type is immutable post-creation to keep transaction integrity
    }

    private var iconSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            Text("ICON").microLabel()
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 56), spacing: 8)], spacing: 8) {
                ForEach(SFSymbolPalette.options, id: \.self) { symbol in
                    Button {
                        icon = symbol
                    } label: {
                        ZStack {
                            Rectangle()
                                .fill(icon == symbol ? Theme.Palette.surfaceHi : Color.clear)
                            Rectangle()
                                .stroke(
                                    icon == symbol ? Theme.Palette.textPrimary : Theme.Palette.hairline,
                                    lineWidth: 0.5
                                )
                            Image(systemName: symbol)
                                .font(.system(size: 18))
                                .foregroundStyle(Theme.Palette.textPrimary)
                        }
                        .frame(height: 48)
                    }
                    .buttonStyle(.plain)
                    .disabled(isSystemImmutable)
                }
            }
        }
    }

    private var canSubmit: Bool {
        !isSystemImmutable
            && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !isSaving
    }

    private func save() async {
        errorMessage = nil
        isSaving = true; defer { isSaving = false }
        do {
            if let editing {
                try await store.updateCategory(id: editing.id, name: name, icon: icon)
                dismiss()
            } else {
                let created = try await store.createCategory(name: name, kind: kind, icon: icon)
                onCreated?(created)
                dismiss()
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

enum SFSymbolPalette {
    static let options: [String] = [
        "tag.fill", "cart.fill", "fork.knife", "car.fill", "bus.fill",
        "fuelpump.fill", "house.fill", "bolt.fill", "wifi", "bag.fill",
        "gift.fill", "creditcard.fill", "banknote.fill", "dollarsign.circle.fill",
        "chart.line.uptrend.xyaxis", "briefcase.fill", "laptopcomputer",
        "graduationcap.fill", "book.fill", "heart.fill", "cross.case.fill",
        "pills.fill", "figure.run", "dumbbell.fill", "tv.fill",
        "gamecontroller.fill", "music.note", "ticket.fill", "airplane",
        "globe", "leaf.fill", "pawprint.fill", "scissors", "wrench.fill",
        "sparkles", "star.fill", "flame.fill", "drop.fill", "cup.and.saucer.fill"
    ]
}
