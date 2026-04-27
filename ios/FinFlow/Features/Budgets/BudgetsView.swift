import SwiftUI

struct BudgetsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    @State private var editing: Category?

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                    }
                    Spacer()
                    Text("BUDGETS").font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
                    Spacer()
                    Image(systemName: "xmark").opacity(0)
                }
                .padding(Theme.Spacing.l)
                HairlineDivider()

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(expenseCategories) { cat in
                            Button { editing = cat } label: {
                                budgetRow(cat)
                            }
                            .buttonStyle(.plain)
                            HairlineDivider()
                        }
                    }
                }
            }
        }
        .task {
            await store.refreshCategories()
            await store.refreshBudgets()
        }
        .sheet(item: $editing) { cat in
            EditBudgetSheet(category: cat)
        }
    }

    private var expenseCategories: [Category] {
        store.categories.filter { $0.kind == .expense && !$0.archived }
    }

    private func budgetRow(_ cat: Category) -> some View {
        let status = store.budgetStatus.first { $0.categoryId == cat.id }
        return VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack {
                IconTile(systemName: cat.icon, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(cat.name.uppercased())
                        .font(FFFont.ui(13, weight: .semibold))
                        .tracking(0.4)
                        .foregroundStyle(Theme.Palette.textPrimary)
                    if let s = status {
                        Text("\(Money.format(s.spent)) / \(Money.format(s.monthlyLimit))")
                            .font(FFFont.mono(11))
                            .tracking(1.0)
                            .foregroundStyle(Theme.Palette.textMuted)
                    } else {
                        Text("NO LIMIT SET").microLabel()
                    }
                }
                Spacer()
                if let s = status {
                    Text(statusLabel(s.status))
                        .font(FFFont.mono(10, weight: .semibold))
                        .tracking(1.2)
                        .foregroundStyle(statusColor(s.status))
                } else {
                    Image(systemName: "plus.circle").foregroundStyle(Theme.Palette.textMuted)
                }
            }
            if let s = status {
                ProgressBarLine(progress: s.ratio)
            }
        }
        .padding(Theme.Spacing.l)
    }

    private func statusLabel(_ s: BudgetStatusItem.Status) -> String {
        switch s {
        case .ok: return "ON TRACK"
        case .warn: return "NEAR LIMIT"
        case .over: return "OVER LIMIT"
        }
    }

    private func statusColor(_ s: BudgetStatusItem.Status) -> Color {
        switch s {
        case .ok: return Theme.Palette.textMuted
        case .warn: return Theme.Palette.textPrimary
        case .over: return Theme.Palette.danger
        }
    }
}

struct EditBudgetSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    let category: Category

    @State private var limit: String = ""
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
                    Text(category.name.uppercased())
                        .font(FFFont.mono(11, weight: .semibold))
                        .tracking(3.0)
                    Spacer()
                    if existingBudget != nil {
                        Button {
                            showDeleteConfirm = true
                        } label: {
                            Image(systemName: "trash").foregroundStyle(Theme.Palette.danger)
                        }
                    } else {
                        Image(systemName: "xmark").opacity(0)
                    }
                }
                .padding(Theme.Spacing.l)
                HairlineDivider()

                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    Text("MONTHLY LIMIT").microLabel()
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("$").font(FFFont.display(28)).foregroundStyle(Theme.Palette.textMuted)
                        TextField("0", text: $limit)
                            .keyboardType(.decimalPad)
                            .font(FFFont.display(40))
                            .foregroundStyle(Theme.Palette.textPrimary)
                    }
                    HairlineDivider()
                }
                .padding(Theme.Spacing.l)

                if let errorMessage {
                    Text(errorMessage).font(FFFont.mono(11)).foregroundStyle(Theme.Palette.danger)
                        .padding(.horizontal, Theme.Spacing.l)
                }

                Spacer()

                PrimaryButton(title: "Save", isBusy: isBusy, isEnabled: Double(limit) ?? 0 > 0) {
                    Task { await save() }
                }
                .padding(Theme.Spacing.l)
            }
        }
        .onAppear {
            if let b = existingBudget {
                limit = String(format: "%.0f", b.monthlyLimit)
            }
        }
        .alert("Delete Budget?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { Task { await delete() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will remove the budget limit for this category.")
        }
    }

    private var existingBudget: Budget? {
        store.budgets.first { $0.categoryId == category.id }
    }

    private func save() async {
        isBusy = true; defer { isBusy = false }
        do {
            try await store.saveBudget(
                categoryId: category.id,
                monthlyLimit: Double(limit) ?? 0,
                existingId: existingBudget?.id
            )
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }

    private func delete() async {
        guard let id = existingBudget?.id else { return }
        isBusy = true; defer { isBusy = false }
        do {
            try await store.deleteBudget(id: id)
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }
}
