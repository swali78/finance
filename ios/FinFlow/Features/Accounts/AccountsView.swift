import SwiftUI

struct AccountsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    @State private var editing: Account?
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
                    Text("ACCOUNTS").font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
                    Spacer()
                    Button { creating = true } label: {
                        Image(systemName: "plus").foregroundStyle(Theme.Palette.textPrimary)
                    }
                }
                .padding(Theme.Spacing.l)
                HairlineDivider()

                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(AccountType.allCases, id: \.self) { type in
                            let accountsOfType = store.accounts.filter { $0.type == type }
                            if !accountsOfType.isEmpty {
                                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                                    Text(type.rawValue.uppercased())
                                        .font(FFFont.mono(10, weight: .semibold))
                                        .tracking(1.5)
                                        .foregroundStyle(Theme.Palette.textMuted)
                                        .padding(.horizontal, Theme.Spacing.l)
                                        .padding(.top, Theme.Spacing.m)

                                    ForEach(accountsOfType) { account in
                                        Button { editing = account } label: {
                                            accountRow(account)
                                        }
                                        .buttonStyle(.plain)
                                        HairlineDivider()
                                    }
                                }
                            }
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
        .task {
            await store.refreshAccounts()
        }
        .sheet(item: $editing) { account in
            EditAccountSheet(account: account)
        }
        .sheet(isPresented: $creating) {
            EditAccountSheet(account: nil)
        }
    }

    private func accountRow(_ account: Account) -> some View {
        HStack(alignment: .center, spacing: Theme.Spacing.m) {
            ZStack {
                Circle()
                    .fill(Color(hex: account.color) ?? Theme.Palette.surfaceHi)
                    .frame(width: 44, height: 44)
                Image(systemName: account.icon)
                    .font(.system(size: 18))
                    .foregroundStyle(Color(hex: account.color) ?? Theme.Palette.textPrimary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(account.name.uppercased())
                    .font(FFFont.ui(13, weight: .semibold))
                    .tracking(0.4)
                    .foregroundStyle(Theme.Palette.textPrimary)
                Text(account.currency)
                    .font(FFFont.mono(10))
                    .foregroundStyle(Theme.Palette.textMuted)
            }

            Spacer()

            Text(Money.format(account.balance, currencyCode: account.currency))
                .font(FFFont.display(17))
                .foregroundStyle(Theme.Palette.textPrimary)
        }
        .padding(Theme.Spacing.l)
    }
}

struct EditAccountSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    let account: Account?

    @State private var name = ""
    @State private var type: AccountType = .checking
    @State private var balance = ""
    @State private var currency = "USD"
    @State private var icon = "banknote"
    @State private var color = "#4A90D9"
    @State private var isBusy = false
    @State private var errorMessage: String?
    @State private var showingCurrencyPicker = false
    @State private var showDeleteConfirm = false

    private let iconOptions = ["banknote", "creditcard", "dollarsign.circle", "building.columns", "wallet.pass", "chart.line.uptrend.xyaxis", "bitcoinsign.circle", "money.bill.wheat", "cart", "giftcard"]

    private let colorOptions = ["#4A90D9", "#34C759", "#FF9500", "#FF3B30", "#AF52DE", "#5856D6", "#FF2D55", "#00C7BE"]

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                    header

                    iconSection

                    colorSection

                    FFTextField(label: "NAME", text: $name)

                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        Text("TYPE").microLabel()
                        HStack {
                            ForEach(AccountType.allCases.prefix(3), id: \.self) { t in
                                CategoryChip(label: t.rawValue.capitalized, selected: type == t) { type = t }
                            }
                        }
                        HStack {
                            ForEach(AccountType.allCases.suffix(3), id: \.self) { t in
                                CategoryChip(label: t.rawValue.capitalized, selected: type == t) { type = t }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Text("BALANCE").microLabel()
                        HStack {
                            Text("$").foregroundStyle(Theme.Palette.textMuted).font(FFFont.display(22))
                            TextField("0.00", text: $balance)
                                .keyboardType(.decimalPad)
                                .font(FFFont.display(26))
                                .foregroundStyle(Theme.Palette.textPrimary)
                        }
                        HairlineDivider()
                    }

                    Button {
                        showingCurrencyPicker = true
                    } label: {
                        HStack {
                            Text("CURRENCY").microLabel()
                            Spacer()
                            Text(currency)
                                .font(FFFont.ui(14, weight: .semibold))
                                .foregroundStyle(Theme.Palette.textPrimary)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.Palette.textMuted)
                        }
                    }
                    .buttonStyle(.plain)

                    if let errorMessage {
                        Text(errorMessage).font(FFFont.mono(11)).foregroundStyle(Theme.Palette.danger)
                    }

                    PrimaryButton(
                        title: "Save",
                        isBusy: isBusy,
                        isEnabled: !name.isEmpty && Double(balance) != nil
                    ) { Task { await save() } }
                }
                .padding(Theme.Spacing.l)
            }
        }
        .onAppear {
            if let a = account {
                name = a.name
                type = a.type
                balance = String(format: "%.2f", a.balance)
                currency = a.currency
                icon = a.icon
                color = a.color
            }
        }
        .sheet(isPresented: $showingCurrencyPicker) {
            CurrencyPickerSheet(selectedCurrency: $currency)
        }
        .alert("Delete Account?", isPresented: $showDeleteConfirm) {
            Button("Delete", role: .destructive) { Task { await delete() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
            }
            Spacer()
            Text(account == nil ? "NEW ACCOUNT" : "EDIT ACCOUNT")
                .font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
            Spacer()
            if account != nil {
                Button { showDeleteConfirm = true } label: {
                    Image(systemName: "trash").foregroundStyle(Theme.Palette.danger)
                }
            } else {
                Image(systemName: "xmark").opacity(0)
            }
        }
    }

    private var iconSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("ICON").microLabel()
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 50))], spacing: 12) {
                ForEach(iconOptions, id: \.self) { iconOption in
                    Button {
                        icon = iconOption
                    } label: {
                        ZStack {
                            Circle()
                                .fill(icon == iconOption ? Theme.Palette.surfaceHi : Color.clear)
                                .frame(width: 44, height: 44)
                            Image(systemName: iconOption)
                                .font(.system(size: 18))
                                .foregroundStyle(icon == iconOption ? Theme.Palette.textPrimary : Theme.Palette.textMuted)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var colorSection: some View {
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
    }

    private func save() async {
        guard let b = Double(balance) else { return }
        isBusy = true; defer { isBusy = false }
        do {
            try await store.saveAccount(
                name: name,
                type: type,
                balance: b,
                currency: currency,
                icon: icon,
                color: color,
                existingId: account?.id
            )
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }

    private func delete() async {
        guard let id = account?.id else { return }
        isBusy = true; defer { isBusy = false }
        do {
            try await store.deleteAccount(id: id)
            dismiss()
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription
        }
    }
}

struct CurrencyPickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedCurrency: String
    @State private var search = ""

    private var filtered: [SupportedCurrency] {
        if search.isEmpty { return CurrencyList.all }
        let q = search.lowercased()
        return CurrencyList.all.filter { $0.code.lowercased().contains(q) || $0.name.lowercased().contains(q) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Palette.background.ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack {
                        Text("SELECT CURRENCY").microLabel()
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                        }
                    }
                    .padding(Theme.Spacing.l)
                    HairlineDivider()

                    HStack(spacing: Theme.Spacing.s) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Theme.Palette.textMuted)
                            .font(.system(size: 13))
                        TextField("SEARCH CURRENCIES…", text: $search)
                            .font(FFFont.mono(12))
                            .foregroundStyle(Theme.Palette.textPrimary)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    }
                    .padding(Theme.Spacing.m)
                    .background(Theme.Palette.surfaceHi)
                    .padding(.horizontal, Theme.Spacing.l)
                    .padding(.vertical, Theme.Spacing.s)
                    HairlineDivider()

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(filtered) { currency in
                                Button {
                                    selectedCurrency = currency.code
                                    dismiss()
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            HStack(spacing: 6) {
                                                Text(currency.symbol)
                                                    .font(FFFont.ui(16, weight: .semibold))
                                                    .foregroundStyle(Theme.Palette.textPrimary)
                                                    .frame(width: 36, alignment: .leading)
                                                Text(currency.code)
                                                    .font(FFFont.mono(13, weight: .semibold))
                                                    .foregroundStyle(Theme.Palette.textPrimary)
                                            }
                                            Text(currency.name.uppercased())
                                                .font(FFFont.mono(10))
                                                .foregroundStyle(Theme.Palette.textMuted)
                                                .tracking(1.0)
                                        }
                                        Spacer()
                                        if selectedCurrency == currency.code {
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
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}
