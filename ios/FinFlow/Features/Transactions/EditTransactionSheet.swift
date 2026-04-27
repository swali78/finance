import SwiftUI

struct EditTransactionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    let transaction: Transaction

    @State private var amount: String
    @State private var type: TransactionType
    @State private var categoryId: String
    @State private var date: Date
    @State private var note: String
    @State private var isBusy = false
    @State private var errorMessage: String?
    @State private var showDeleteConfirm = false

    init(transaction: Transaction) {
        self.transaction = transaction
        _amount = State(initialValue: String(format: "%.2f", transaction.amount))
        _type = State(initialValue: transaction.type)
        _categoryId = State(initialValue: transaction.categoryId)
        _date = State(initialValue: transaction.date)
        _note = State(initialValue: transaction.note)
    }

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                    }
                    Spacer()
                    Text("EDIT ENTRY")
                        .font(FFFont.mono(11, weight: .semibold))
                        .tracking(3.0)
                    Spacer()
                    Button {
                        showDeleteConfirm = true
                    } label: {
                        Image(systemName: "trash").foregroundStyle(Theme.Palette.danger)
                    }
                }
                .padding(Theme.Spacing.l)
                HairlineDivider()

                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                        VStack(spacing: Theme.Spacing.s) {
                            Text("AMOUNT").microLabel()
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text("$").font(FFFont.display(30)).foregroundStyle(Theme.Palette.textMuted)
                                TextField("0.00", text: $amount)
                                    .keyboardType(.decimalPad)
                                    .font(FFFont.display(44))
                                    .foregroundStyle(Theme.Palette.textPrimary)
                                    .multilineTextAlignment(.center)
                                    .frame(maxWidth: 200)
                            }
                            HairlineDivider().frame(width: 200)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, Theme.Spacing.l)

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

                        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                            Text("DATE").microLabel()
                            DatePicker("", selection: $date, displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .labelsHidden()
                                .tint(.white)
                            HairlineDivider()
                        }

                        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                            Text("MEMORANDUM").microLabel()
                            TextField("", text: $note, axis: .vertical)
                                .font(FFFont.ui(15))
                                .foregroundStyle(Theme.Palette.textPrimary)
                                .lineLimit(2...4)
                            HairlineDivider()
                        }

                        if let errorMessage {
                            Text(errorMessage)
                                .font(FFFont.mono(11))
                                .foregroundStyle(Theme.Palette.danger)
                        }
                    }
                    .padding(Theme.Spacing.l)
                }

                PrimaryButton(title: "Save Changes", isBusy: isBusy, isEnabled: Double(amount) ?? 0 > 0) {
                    Task { await save() }
                }
                .padding(Theme.Spacing.l)
            }
        }
        .alert("Delete Transaction?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { Task { await delete() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
    }

    private func save() async {
        isBusy = true; defer { isBusy = false }
        do {
            let body = CreateTransactionBody(
                type: type.rawValue,
                amount: Double(amount) ?? 0,
                categoryId: categoryId,
                date: date,
                note: note,
                accountId: transaction.accountId,
                tags: transaction.tags,
                currency: transaction.currency,
                exchangeRate: transaction.exchangeRate
            )
            _ = try await store.updateTransaction(id: transaction.id, body: body)
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }

    private func delete() async {
        isBusy = true; defer { isBusy = false }
        do {
            try await store.deleteTransaction(id: transaction.id)
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }
}
