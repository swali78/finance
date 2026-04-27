import SwiftUI
import LocalAuthentication

struct SettingsView: View {
    @Environment(AuthStore.self) private var auth
    @Environment(DataStore.self) private var store
    @Environment(LockState.self) private var lock
    @State private var biometric = false
    @State private var haptics = true
    @State private var darkMode = false
    @State private var refreshMinutes: Int = 15
    @State private var showingBudgets = false
    @State private var showingGoals = false
    @State private var showingRecurring = false
    @State private var showingCategories = false
    @State private var showingAccounts = false

    @State private var showingShare = false
    @State private var exportData: Data?
    @State private var showingCurrencyPicker = false
    @State private var currencySearch = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Palette.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        TopBar(leading: .menu, title: "FINFLOW")
                        HairlineDivider()

                        header.padding(.vertical, Theme.Spacing.xl)
                        HairlineDivider()

                        profileSection
                        HairlineDivider()

                        standardsSection
                        HairlineDivider()

                        interfaceSection
                        HairlineDivider()

                        toolsSection
                        HairlineDivider()

                        dangerSection
                        HairlineDivider()

                        footer
                            .padding(.vertical, Theme.Spacing.xxl)
                    }
                }
            }
            .task {
                if let p = auth.currentUser?.preferences {
                    biometric = p.biometricEnabled
                    haptics = p.hapticsEnabled
                    refreshMinutes = p.refreshIntervalMinutes
                    darkMode = p.darkModeEnabled
                }
            }
            .sheet(isPresented: $showingBudgets) { BudgetsView() }
            .sheet(isPresented: $showingGoals) { GoalsView() }
            .sheet(isPresented: $showingRecurring) { RecurringRulesView() }
            .sheet(isPresented: $showingCategories) { CategoryListView() }
            .sheet(isPresented: $showingAccounts) { AccountsView() }

            .sheet(isPresented: $showingShare) {
                if let data = exportData, let url = writeTemp(data) {
                    ShareSheet(items: [url])
                }
            }
            .sheet(isPresented: $showingCurrencyPicker) {
                currencyPickerSheet
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("SYSTEM / PREFERENCES").microLabel()
            Text("Settings")
                .font(FFFont.display(40))
                .foregroundStyle(Theme.Palette.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Theme.Spacing.l)
    }

    private var profileSection: some View {
        sectionGroup(title: "PROFILE") {
            row(label: "ACCOUNT IDENTIFIER", value: auth.currentUser?.email.uppercased() ?? "—")
            row(label: "NAME", value: auth.currentUser?.name.uppercased() ?? "—")
        }
    }

    private var standardsSection: some View {
        sectionGroup(title: "FINANCIAL STANDARDS") {
            Button { showingCurrencyPicker = true } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("BASE CURRENCY").microLabel()
                        let code = auth.currentUser?.baseCurrency ?? "USD"
                        let name = CurrencyList.all.first(where: { $0.code == code })?.name ?? code
                        Text("\(code) · \(name)")
                            .font(FFFont.ui(14, weight: .semibold))
                            .foregroundStyle(Theme.Palette.textPrimary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.Palette.textMuted)
                }
                .padding(Theme.Spacing.l)
            }
            .buttonStyle(.plain)
            row(label: "TAX JURISDICTION", value: (auth.currentUser?.taxJurisdiction ?? "US"))
        }
    }

    private var interfaceSection: some View {
        sectionGroup(title: "INTERFACE") {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dark Mode")
                        .font(FFFont.ui(14, weight: .semibold))
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text("ALWAYS USE DARK THEME").microLabel()
                }
                Spacer()
                Toggle("", isOn: $darkMode)
                    .labelsHidden()
                    .tint(.white)
                    .onChange(of: darkMode) { _, _ in persist() }
            }.padding(Theme.Spacing.l)
            HairlineDivider()
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Biometric Authentication")
                        .font(FFFont.ui(14, weight: .semibold))
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text("REQUIRE FACE ID FOR ALL TRANSFERS").microLabel()
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { biometric },
                    set: { newValue in
                        if newValue {
                            requestBiometric { ok in
                                biometric = ok
                                persist()
                                // Once enabled, force a re-lock so protection takes effect
                                // immediately on next foreground without waiting for background.
                                if ok { lock.lock() }
                            }
                        } else {
                            biometric = false
                            persist()
                            // Disabling protection should drop any pending gate.
                            lock.markUnlocked()
                        }
                    }
                ))
                .labelsHidden()
                .tint(.white)
            }.padding(Theme.Spacing.l)
            HairlineDivider()
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Haptic Feedback")
                        .font(FFFont.ui(14, weight: .semibold))
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text("TACTILE CONFIRMATION ON INPUT").microLabel()
                }
                Spacer()
                Toggle("", isOn: $haptics)
                    .labelsHidden()
                    .tint(.white)
                    .onChange(of: haptics) { _, _ in persist() }
            }.padding(Theme.Spacing.l)
            HairlineDivider()
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Data Refresh Rate")
                        .font(FFFont.ui(14, weight: .semibold))
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text("EVERY \(refreshMinutes) MINUTES · STANDARD").microLabel()
                }
                Spacer()
                Picker("", selection: $refreshMinutes) {
                    ForEach([5, 15, 30, 60], id: \.self) { v in
                        Text("\(v) MIN").tag(v)
                    }
                }
                .pickerStyle(.menu)
                .tint(Theme.Palette.textPrimary)
                .onChange(of: refreshMinutes) { _, _ in persist() }
            }.padding(Theme.Spacing.l)
        }
    }

    private var toolsSection: some View {
        sectionGroup(title: "TOOLS") {
            actionRow(label: "CATEGORIES", subtitle: "MANAGE INCOME & EXPENSE TYPES") { showingCategories = true }
            HairlineDivider()
            actionRow(label: "ACCOUNTS", subtitle: "BANK · CARD · CASH") { showingAccounts = true }
            HairlineDivider()
            actionRow(label: "BUDGETS", subtitle: "PER-CATEGORY MONTHLY LIMITS") { showingBudgets = true }
            HairlineDivider()
            actionRow(label: "SAVINGS GOALS", subtitle: "RESERVE TARGETS") { showingGoals = true }
            HairlineDivider()
            actionRow(label: "RECURRING ENTRIES", subtitle: "AUTOMATED LEDGER RULES") { showingRecurring = true }
            HairlineDivider()
            actionRow(label: "EXPORT LEDGER · CSV", subtitle: "DOWNLOAD TRANSACTION HISTORY") {
                Task {
                    if let data = try? await store.exportCSV(from: nil, to: nil) {
                        exportData = data; showingShare = true
                    }
                }
            }
        }
    }

    private var dangerSection: some View {
        sectionGroup(title: "SYSTEM") {
            actionRow(label: "CLEAR LOCAL CACHE", subtitle: "PRESS AND HOLD · 5S SYNC") {
                store.reset()
            }
            HairlineDivider()
            Button {
                Task { await auth.logout(); store.reset() }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SIGN OUT OF ALL DEVICES")
                            .font(FFFont.ui(14, weight: .semibold))
                            .foregroundStyle(Theme.Palette.danger)
                        Text("END AUTHENTICATED SESSION").microLabel()
                    }
                    Spacer()
                    Image(systemName: "rectangle.portrait.and.arrow.right").foregroundStyle(Theme.Palette.danger)
                }
                .padding(Theme.Spacing.l)
            }
            .buttonStyle(.plain)
        }
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("FIN·FLOW TERMINAL · V1.0 · STABLE").microLabel()
            Text("© 2026 PRECISION SYSTEMS INC.").microLabel()
                .foregroundStyle(Theme.Palette.textDim)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Helpers

    private func sectionGroup<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .microLabel()
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.top, Theme.Spacing.l)
                .padding(.bottom, Theme.Spacing.s)
            content()
        }
    }

    private func row(label: String, value: String) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).microLabel()
                Text(value)
                    .font(FFFont.ui(14, weight: .semibold))
                    .foregroundStyle(Theme.Palette.textPrimary)
            }
            Spacer()
        }
        .padding(Theme.Spacing.l)
    }

    private func actionRow(label: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(FFFont.ui(14, weight: .semibold))
                        .foregroundStyle(Theme.Palette.textPrimary)
                    Text(subtitle).microLabel()
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.Palette.textMuted)
            }
            .padding(Theme.Spacing.l)
        }
        .buttonStyle(.plain)
    }

    private func persist() {
        Task {
            await auth.updateProfile(UpdateProfileBody(
                name: nil,
                baseCurrency: nil,
                taxJurisdiction: nil,
                preferences: UserProfile.Preferences(
                    biometricEnabled: biometric,
                    hapticsEnabled: haptics,
                    refreshIntervalMinutes: refreshMinutes,
                    darkModeEnabled: darkMode,
                    notificationsEnabled: true
                )
            ))
        }
    }

    private func requestBiometric(completion: @escaping (Bool) -> Void) {
        let ctx = LAContext()
        var err: NSError?
        if ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) {
            ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,
                               localizedReason: "Protect your FinFlow ledger") { ok, _ in
                DispatchQueue.main.async { completion(ok) }
            }
        } else {
            completion(false)
        }
    }

    private func writeTemp(_ data: Data) -> URL? {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("finflow-transactions.csv")
        try? data.write(to: url)
        return url
    }

    private var filteredCurrencies: [SupportedCurrency] {
        if currencySearch.isEmpty { return CurrencyList.all }
        let q = currencySearch.lowercased()
        return CurrencyList.all.filter {
            $0.code.lowercased().contains(q) || $0.name.lowercased().contains(q)
        }
    }

    private var currencyPickerSheet: some View {
        NavigationStack {
            ZStack {
                Theme.Palette.background.ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack {
                        Text("SELECT CURRENCY").microLabel()
                        Spacer()
                        Button { showingCurrencyPicker = false } label: {
                            Image(systemName: "xmark")
                                .foregroundStyle(Theme.Palette.textPrimary)
                        }
                    }
                    .padding(Theme.Spacing.l)
                    HairlineDivider()

                    HStack(spacing: Theme.Spacing.s) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Theme.Palette.textMuted)
                            .font(.system(size: 13))
                        TextField("SEARCH CURRENCIES…", text: $currencySearch)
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
                            ForEach(filteredCurrencies) { currency in
                                let isSelected = (auth.currentUser?.baseCurrency ?? "USD") == currency.code
                                Button {
                                    Task {
                                        await auth.updateProfile(UpdateProfileBody(
                                            name: nil,
                                            baseCurrency: currency.code,
                                            taxJurisdiction: nil,
                                            preferences: nil
                                        ))
                                        showingCurrencyPicker = false
                                        currencySearch = ""
                                    }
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
                                        if isSelected {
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
