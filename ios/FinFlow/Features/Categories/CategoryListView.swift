import SwiftUI

struct CategoryListView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store

    @State private var showingForm = false
    @State private var editing: Category?
    @State private var pendingDelete: Category?
    @State private var filterKind: TransactionType = .expense
    @State private var actionError: String?

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                HairlineDivider()
                kindToggle
                    .padding(.horizontal, Theme.Spacing.l)
                    .padding(.vertical, Theme.Spacing.m)
                HairlineDivider()

                if filteredCategories.isEmpty {
                    emptyState
                } else {
                    list
                }

                if let actionError {
                    Text(actionError)
                        .font(FFFont.mono(11))
                        .foregroundStyle(Theme.Palette.danger)
                        .padding(Theme.Spacing.l)
                }
            }
        }
        .task { if store.categories.isEmpty { await store.refreshCategories() } }
        .sheet(isPresented: $showingForm) {
            CategoryFormView(defaultKind: filterKind)
        }
        .sheet(item: $editing) { cat in
            CategoryFormView(editing: cat, defaultKind: cat.kind)
        }
        .alert(
            "Delete \(pendingDelete?.name ?? "category")?",
            isPresented: deleteAlertBinding,
            presenting: pendingDelete
        ) { cat in
            Button("Cancel", role: .cancel) { pendingDelete = nil }
            Button("Delete", role: .destructive) {
                Task { await performDelete(cat) }
            }
        } message: { _ in
            Text("Existing transactions will keep their reference but the category will no longer be selectable.")
        }
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
            }
            Spacer()
            Text("CATEGORIES")
                .font(FFFont.mono(11, weight: .semibold))
                .tracking(3.0)
                .foregroundStyle(Theme.Palette.textPrimary)
            Spacer()
            Button { showingForm = true } label: {
                Image(systemName: "plus").foregroundStyle(Theme.Palette.textPrimary)
            }
            .accessibilityLabel("Create category")
        }
        .padding(Theme.Spacing.l)
    }

    private var kindToggle: some View {
        HStack(spacing: Theme.Spacing.s) {
            CategoryChip(label: "EXPENSE", selected: filterKind == .expense) { filterKind = .expense }
            CategoryChip(label: "INCOME",  selected: filterKind == .income)  { filterKind = .income }
            Spacer()
        }
    }

    private var list: some View {
        List {
            ForEach(filteredCategories) { cat in
                row(cat)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Theme.Palette.background)
                    .listRowSeparator(.hidden)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if !cat.isSystem {
                            Button(role: .destructive) {
                                pendingDelete = cat
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            Button {
                                editing = cat
                            } label: {
                                Label("Edit", systemImage: "pencil")
                            }
                            .tint(.gray)
                        }
                    }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.Palette.background)
    }

    private func row(_ cat: Category) -> some View {
        Button {
            if !cat.isSystem { editing = cat }
        } label: {
            HStack(spacing: Theme.Spacing.m) {
                ZStack {
                    Rectangle()
                        .stroke(Theme.Palette.hairline, lineWidth: 0.5)
                        .frame(width: 36, height: 36)
                    Image(systemName: cat.icon)
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.Palette.textPrimary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(cat.name.uppercased())
                        .font(FFFont.ui(13, weight: .semibold))
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text(cat.isSystem ? "SYSTEM" : "CUSTOM")
                        .microLabel()
                }
                Spacer()
                if cat.isSystem {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.Palette.textMuted)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.Palette.textMuted)
                }
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.vertical, Theme.Spacing.m)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            HairlineDivider()
        }
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.l) {
            Spacer()
            Image(systemName: "tray")
                .font(.system(size: 36))
                .foregroundStyle(Theme.Palette.textMuted)
            Text("NO \(filterKind.rawValue.uppercased()) CATEGORIES").microLabel()
            Text("Create your first category to start tagging transactions.")
                .font(FFFont.ui(13))
                .foregroundStyle(Theme.Palette.textMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Spacing.xl)
            PrimaryButton(
                title: "Create your first category",
                isBusy: false,
                isEnabled: true
            ) {
                showingForm = true
            }
            .padding(.horizontal, Theme.Spacing.xl)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var filteredCategories: [Category] {
        store.categories
            .filter { $0.kind == filterKind && !$0.archived }
            .sorted { lhs, rhs in
                if lhs.isSystem != rhs.isSystem { return lhs.isSystem && !rhs.isSystem }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
    }

    private var deleteAlertBinding: Binding<Bool> {
        Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )
    }

    private func performDelete(_ cat: Category) async {
        do {
            try await store.deleteCategory(id: cat.id)
            actionError = nil
        } catch {
            actionError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
        pendingDelete = nil
    }
}
