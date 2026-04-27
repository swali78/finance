import SwiftUI

struct LedgerView: View {
    @Environment(DataStore.self) private var store
    @State private var filter = TransactionFilter()
    @State private var showingFilter = false
    @State private var editing: Transaction?

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Palette.background.ignoresSafeArea()
                VStack(spacing: 0) {
                    TopBar(
                        leading: .menu,
                        title: "FINFLOW",
                        trailing: AnyView(
                            Button { showingFilter = true } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 15))
                                    .foregroundStyle(Theme.Palette.textPrimary)
                            }
                        )
                    )
                    HairlineDivider()

                    header
                        .padding(.vertical, Theme.Spacing.xl)

                    HairlineDivider()

                    searchBar

                    HairlineDivider()

                    if store.transactions.isEmpty {
                        Spacer()
                        Text("NO ENTRIES").microLabel()
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                                ForEach(grouped, id: \.key) { group in
                                    Section {
                                        ForEach(group.value) { t in
                                            Button { editing = t } label: {
                                                TransactionRow(transaction: t, category: store.categoryById[t.categoryId])
                                            }
                                            .buttonStyle(.plain)
                                            HairlineDivider()
                                        }
                                    } header: {
                                        sectionHeader(title: group.key)
                                    }
                                }
                            }
                        }
                    }

                    Spacer(minLength: 0)

                    Button {
                        Task {
                            if let data = try? await store.exportCSV(from: filter.from, to: filter.to),
                               let url = writeTemp(data: data) {
                                NotificationCenter.default.post(name: .exportCSVReady, object: url)
                            }
                        }
                    } label: {
                        Text("EXPORT LEDGER")
                            .font(FFFont.mono(12, weight: .semibold))
                            .tracking(2.0)
                            .foregroundStyle(Color.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Color.white)
                    }
                    .buttonStyle(.plain)
                    .padding(Theme.Spacing.l)
                }
            }
            .task {
                await store.refreshCategories()
                await store.refreshTransactions(reset: true, filter: filter)
            }
            .sheet(isPresented: $showingFilter) {
                FilterSheet(filter: $filter) { f in
                    Task { await store.refreshTransactions(reset: true, filter: f) }
                }
            }
            .sheet(item: $editing) { t in
                EditTransactionSheet(transaction: t)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        VStack(spacing: Theme.Spacing.s) {
            Text("TOTAL OUTFLOW").microLabel()
            Text(Money.format(totalOutflow))
                .font(FFFont.display(52))
                .foregroundStyle(Theme.Palette.textPrimary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(monthLabel).microLabel()
        }
        .frame(maxWidth: .infinity)
    }

    private var searchBar: some View {
        HStack(spacing: Theme.Spacing.s) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.Palette.textMuted)
            TextField("SEARCH", text: $filter.search)
                .font(FFFont.mono(12))
                .tracking(1.5)
                .foregroundStyle(Theme.Palette.textPrimary)
                .textInputAutocapitalization(.characters)
                .onSubmit {
                    Task { await store.refreshTransactions(reset: true, filter: filter) }
                }
        }
        .padding(Theme.Spacing.m)
    }

    private func sectionHeader(title: String) -> some View {
        HStack {
            Text(title).microLabel()
            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.vertical, Theme.Spacing.s)
        .background(Theme.Palette.background)
    }

    private var totalOutflow: Double {
        store.transactions.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }

    private var monthLabel: String {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"
        return f.string(from: Date()).uppercased()
    }

    private var grouped: [(key: String, value: [Transaction])] {
        let groups = Dictionary(grouping: store.transactions) { RelativeDay.title(for: $0.date) }
        return groups.sorted { first, second in
            let d1 = first.value.first?.date ?? .distantPast
            let d2 = second.value.first?.date ?? .distantPast
            return d1 > d2
        }
    }

    private func writeTemp(data: Data) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("finflow-export.csv")
        try? data.write(to: url)
        return url
    }
}

extension Notification.Name {
    static let exportCSVReady = Notification.Name("FinFlow.ExportCSVReady")
}
