import SwiftUI

struct AddTransactionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store

    @State private var amountString: String = ""
    @State private var type: TransactionType = .expense
    @State private var categoryId: String?
    @State private var date: Date = Date()
    @State private var note: String = ""
    @State private var accountId: String?
    @State private var selectedTags: Set<String> = []
    @State private var currency: String = "USD"
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showingAccountPicker = false
    @State private var showingTagPicker = false
    @State private var showingCategoryForm = false

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                HairlineDivider()

                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                        amountField
                            .padding(.top, Theme.Spacing.xxl)
                            .frame(maxWidth: .infinity)

                        typeRow

                        categorySection

                        dateSection

                        accountSection

                        if !store.accounts.isEmpty {
                            currencySection
                        }

                        tagsSection

                        memoSection

                        if let errorMessage {
                            Text(errorMessage)
                                .font(FFFont.mono(11))
                                .foregroundStyle(Theme.Palette.danger)
                        }
                    }
                    .padding(Theme.Spacing.l)
                }

                PrimaryButton(
                    title: "Record Transaction",
                    isBusy: isSaving,
                    isEnabled: amountValue > 0 && categoryId != nil
                ) { Task { await save() } }
                    .padding(Theme.Spacing.l)
            }
        }
        .task {
            if store.categories.isEmpty { await store.refreshCategories() }
            if store.accounts.isEmpty { await store.refreshAccounts() }
            if store.tags.isEmpty { await store.refreshTags() }
            if categoryId == nil {
                categoryId = filteredCategories.first?.id
            }
            if accountId == nil {
                accountId = store.accounts.first?.id
            }
        }
        .sheet(isPresented: $showingAccountPicker) {
            AccountPickerSheet(selectedAccountId: $accountId)
        }
        .sheet(isPresented: $showingTagPicker) {
            TagPickerSheet(selectedTags: $selectedTags)
        }
        .sheet(isPresented: $showingCategoryForm) {
            CategoryFormView(defaultKind: type) { created in
                // Auto-select the newly created category in this transaction.
                categoryId = created.id
                if created.kind != type { type = created.kind }
            }
        }
    }

    private var hasMatchingCategories: Bool { !filteredCategories.isEmpty }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
            }
            Spacer()
            Text("FINFLOW")
                .font(FFFont.mono(11, weight: .semibold))
                .tracking(3.0)
            Spacer()
            Button { dismiss() } label: {
                Text("SAVE").microLabel().foregroundStyle(Theme.Palette.textMuted)
            }
        }
        .padding(Theme.Spacing.l)
    }

    private var amountField: some View {
        VStack(spacing: Theme.Spacing.s) {
            Text("AMOUNT").microLabel()
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("$")
                    .font(FFFont.display(40))
                    .foregroundStyle(Theme.Palette.textMuted)
                TextField("0.00", text: $amountString)
                    .keyboardType(.decimalPad)
                    .font(FFFont.display(54))
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 220)
            }
            Rectangle().fill(Theme.Palette.hairline).frame(width: 220, height: 0.5)
        }
        .frame(maxWidth: .infinity)
    }

    private var typeRow: some View {
        HStack {
            Text("TYPE").microLabel()
            Spacer()
            CategoryChip(label: "EXPENSE", selected: type == .expense) { type = .expense; categoryId = filteredCategories.first?.id }
            CategoryChip(label: "INCOME",  selected: type == .income)  { type = .income;  categoryId = filteredCategories.first?.id }
        }
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            Text("CATEGORY").microLabel()
            if filteredCategories.isEmpty {
                Button { showingCategoryForm = true } label: {
                    HStack {
                        Image(systemName: "plus.circle")
                        Text("Create your first \(type.rawValue) category")
                            .font(FFFont.ui(13, weight: .semibold))
                    }
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(Theme.Spacing.l)
                    .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
                }
                .buttonStyle(.plain)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], alignment: .leading, spacing: 8) {
                ForEach(filteredCategories) { cat in
                    CategoryChip(label: cat.name.uppercased(), selected: cat.id == categoryId) {
                        categoryId = cat.id
                    }
                }
                Button { showingCategoryForm = true } label: {
                    Text("+").font(FFFont.ui(18))
                        .foregroundStyle(Theme.Palette.textPrimary)
                        .frame(width: 44, height: 36)
                        .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Create new category")
            }
        }
    }

    private var dateSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("DATE").microLabel()
            DatePicker("", selection: $date, displayedComponents: [.date])
                .datePickerStyle(.compact)
                .labelsHidden()
                .tint(.white)
            HairlineDivider()
        }
    }

    private var accountSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("ACCOUNT").microLabel()
            Button { showingAccountPicker = true } label: {
                HStack {
                    if let account = store.accountById[accountId ?? ""] {
                        Image(systemName: account.icon)
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.Palette.textMuted)
                        Text(account.name)
                            .font(FFFont.ui(16))
                            .foregroundStyle(Theme.Palette.textPrimary)
                    } else {
                        Text("Select Account")
                            .font(FFFont.ui(16))
                            .foregroundStyle(Theme.Palette.textMuted)
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.Palette.textMuted)
                }
                .padding(.vertical, Theme.Spacing.s)
            }
            .buttonStyle(.plain)
            HairlineDivider()
        }
    }

    private var currencySection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("CURRENCY").microLabel()
            HStack {
                Text(currency)
                    .font(FFFont.ui(16))
                    .foregroundStyle(Theme.Palette.textPrimary)
                Spacer()
                if currency != "USD" {
                    Text(Money.format(amountValue, currencyCode: currency))
                        .font(FFFont.mono(12))
                        .foregroundStyle(Theme.Palette.textMuted)
                }
            }
            .padding(.vertical, Theme.Spacing.s)
            HairlineDivider()
        }
    }

    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("TAGS").microLabel()
            Button { showingTagPicker = true } label: {
                HStack {
                    if selectedTags.isEmpty {
                        Text("Add tags...")
                            .font(FFFont.ui(14))
                            .foregroundStyle(Theme.Palette.textMuted)
                    } else {
                        ForEach(Array(selectedTags), id: \.self) { tagId in
                            if let tag = store.tagById[tagId] {
                                Text("#\(tag.name)")
                                    .font(FFFont.mono(10))
                                    .foregroundStyle(Theme.Palette.textPrimary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color(hex: tag.color)?.opacity(0.3))
                                    .cornerRadius(4)
                            }
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.Palette.textMuted)
                }
                .padding(.vertical, Theme.Spacing.s)
            }
            .buttonStyle(.plain)
            HairlineDivider()
        }
    }

    private var memoSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("MEMORANDUM").microLabel()
            TextField("ENTER TRANSACTION DETAILS…", text: $note, axis: .vertical)
                .font(FFFont.ui(15))
                .foregroundStyle(Theme.Palette.textPrimary)
                .lineLimit(2...4)
            HairlineDivider()
        }
    }

    private var filteredCategories: [Category] {
        store.categories.filter { $0.kind == type && !$0.archived }
    }

    private var amountValue: Double {
        Double(amountString.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private func save() async {
        guard amountValue > 0, let categoryId else { return }
        isSaving = true; defer { isSaving = false }
        do {
            let body = CreateTransactionBody(
                type: type.rawValue,
                amount: amountValue,
                categoryId: categoryId,
                date: date,
                note: note.isEmpty ? nil : note,
                accountId: accountId,
                tags: selectedTags.isEmpty ? nil : Array(selectedTags),
                currency: currency,
                exchangeRate: nil
            )
            _ = try await store.createTransaction(body)
            await store.refreshDashboard()
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
