import SwiftUI

struct RecurringRulesView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    @State private var editing: RecurringRule?
    @State private var creating = false

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                    }
                    Spacer()
                    Text("RECURRING").font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
                    Spacer()
                    Button { creating = true } label: {
                        Image(systemName: "plus").foregroundStyle(Theme.Palette.textPrimary)
                    }
                }
                .padding(Theme.Spacing.l)
                HairlineDivider()

                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.recurring) { rule in
                            Button { editing = rule } label: {
                                row(rule)
                            }
                            .buttonStyle(.plain)
                            HairlineDivider()
                        }
                        if store.recurring.isEmpty {
                            Text("NO RECURRING ENTRIES").microLabel()
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, Theme.Spacing.xxl)
                        }
                    }
                }
            }
        }
        .task {
            await store.refreshCategories()
            await store.refreshRecurring()
        }
        .sheet(item: $editing) { r in
            EditRecurringSheet(rule: r)
        }
        .sheet(isPresented: $creating) {
            EditRecurringSheet(rule: nil)
        }
    }

    private func row(_ r: RecurringRule) -> some View {
        let cat = store.categoryById[r.categoryId]
        return HStack(alignment: .center, spacing: Theme.Spacing.m) {
            IconTile(systemName: cat?.icon ?? "arrow.triangle.2.circlepath")
            VStack(alignment: .leading, spacing: 2) {
                Text(r.name.uppercased())
                    .font(FFFont.ui(13, weight: .semibold))
                    .tracking(0.4)
                    .foregroundStyle(Theme.Palette.textPrimary)
                Text("\(r.cadence.rawValue.uppercased()) · NEXT \(formatNext(r.nextRunAt))")
                    .microLabel()
            }
            Spacer()
            Text(Money.signedFormat(r.type == .income ? r.amount : -r.amount))
                .font(FFFont.display(17))
                .foregroundStyle(Theme.Palette.textPrimary)
        }
        .padding(Theme.Spacing.l)
    }

    private func formatNext(_ date: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "dd MMM"
        return f.string(from: date).uppercased()
    }
}

struct EditRecurringSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    let rule: RecurringRule?

    @State private var name = ""
    @State private var amount = ""
    @State private var type: TransactionType = .expense
    @State private var categoryId: String?
    @State private var cadence: RecurringRule.Cadence = .monthly
    @State private var anchorDate = Date()
    @State private var active = true
    @State private var isBusy = false
    @State private var errorMessage: String?
    @State private var showDeleteConfirm = false

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                        }
                        Spacer()
                        Text(rule == nil ? "NEW RULE" : "EDIT RULE")
                            .font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
                        Spacer()
                        if rule != nil {
                            Button { showDeleteConfirm = true } label: {
                                Image(systemName: "trash").foregroundStyle(Theme.Palette.danger)
                            }
                        } else {
                            Image(systemName: "xmark").opacity(0)
                        }
                    }
                    HairlineDivider()

                    FFTextField(label: "NAME", text: $name)

                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Text("AMOUNT").microLabel()
                        HStack {
                            Text("$").foregroundStyle(Theme.Palette.textMuted).font(FFFont.display(22))
                            TextField("0", text: $amount)
                                .keyboardType(.decimalPad)
                                .font(FFFont.display(26))
                                .foregroundStyle(Theme.Palette.textPrimary)
                        }
                        HairlineDivider()
                    }

                    HStack {
                        Text("TYPE").microLabel()
                        Spacer()
                        CategoryChip(label: "EXPENSE", selected: type == .expense) { type = .expense }
                        CategoryChip(label: "INCOME",  selected: type == .income)  { type = .income }
                    }

                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        Text("CATEGORY").microLabel()
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], alignment: .leading, spacing: 8) {
                            ForEach(store.categories.filter { $0.kind == type && !$0.archived }) { cat in
                                CategoryChip(label: cat.name.uppercased(), selected: cat.id == categoryId) {
                                    categoryId = cat.id
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        Text("CADENCE").microLabel()
                        HStack {
                            ForEach(RecurringRule.Cadence.allCases, id: \.self) { c in
                                CategoryChip(label: c.rawValue.uppercased(), selected: cadence == c) { cadence = c }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Text("ANCHOR DATE").microLabel()
                        DatePicker("", selection: $anchorDate, displayedComponents: .date)
                            .datePickerStyle(.compact)
                            .labelsHidden()
                            .tint(.white)
                        HairlineDivider()
                    }

                    if rule != nil {
                        Toggle(isOn: $active) {
                            Text("ACTIVE").microLabel()
                        }
                        .tint(.white)
                    }

                    if let errorMessage {
                        Text(errorMessage).font(FFFont.mono(11)).foregroundStyle(Theme.Palette.danger)
                    }

                    PrimaryButton(
                        title: "Save",
                        isBusy: isBusy,
                        isEnabled: !name.isEmpty && Double(amount) ?? 0 > 0 && categoryId != nil
                    ) { Task { await save() } }
                }
                .padding(Theme.Spacing.l)
            }
        }
        .onAppear {
            if let r = rule {
                name = r.name
                amount = String(format: "%.2f", r.amount)
                type = r.type
                categoryId = r.categoryId
                cadence = r.cadence
                anchorDate = r.anchorDate
                active = r.active
            }
        }
        .alert("Delete Rule?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) {
                guard let r = rule else { return }
                Task { await delete(r) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
    }

    private func save() async {
        guard let catId = categoryId, let v = Double(amount) else { return }
        isBusy = true; defer { isBusy = false }
        do {
            let body = RecurringCreateBody(
                name: name,
                type: type.rawValue,
                amount: v,
                categoryId: catId,
                accountId: "Main Ledger",
                note: "",
                cadence: cadence.rawValue,
                anchorDate: anchorDate,
                active: rule == nil ? nil : active
            )
            try await store.saveRecurring(body, existingId: rule?.id)
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }

    private func delete(_ r: RecurringRule) async {
        isBusy = true; defer { isBusy = false }
        do {
            try await store.deleteRecurring(id: r.id)
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }
}
