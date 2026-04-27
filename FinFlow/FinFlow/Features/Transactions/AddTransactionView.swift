import SwiftUI

struct AddTransactionView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store

    @State private var amountString: String = ""
    @State private var type: TransactionType = .expense
    @State private var categoryId: String?
    @State private var date: Date = Date()
    @State private var note: String = ""
    @State private var account: String = "Main Ledger"
    @State private var isSaving = false
    @State private var errorMessage: String?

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
                    title: "Execute Entry",
                    isBusy: isSaving,
                    isEnabled: amountValue > 0 && categoryId != nil
                ) { Task { await save() } }
                    .padding(Theme.Spacing.l)
            }
        }
        .task {
            if store.categories.isEmpty { await store.refreshCategories() }
            if categoryId == nil {
                categoryId = filteredCategories.first?.id
            }
        }
    }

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
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], alignment: .leading, spacing: 8) {
                ForEach(filteredCategories) { cat in
                    CategoryChip(label: cat.name.uppercased(), selected: cat.id == categoryId) {
                        categoryId = cat.id
                    }
                }
                Button {} label: {
                    Text("+").font(FFFont.ui(18))
                        .foregroundStyle(Theme.Palette.textPrimary)
                        .frame(width: 44, height: 36)
                        .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
                }
                .buttonStyle(.plain)
                .hidden()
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
            HStack {
                Text(account)
                    .font(FFFont.ui(16))
                    .foregroundStyle(Theme.Palette.textPrimary)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.Palette.textMuted)
            }
            .padding(.vertical, Theme.Spacing.s)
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
                account: account
            )
            _ = try await store.createTransaction(body)
            await store.refreshDashboard()
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
