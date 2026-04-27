import SwiftUI
import Charts

struct DashboardView: View {
    @Environment(DataStore.self) private var store
    @Environment(AuthStore.self) private var auth
    @State private var showBalanceDetail = false
    @State private var editing: Transaction?
    @State private var showingAddTransaction = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Palette.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        TopBar(leading: .menu, title: "FINFLOW")
                        HairlineDivider()

                        header
                            .padding(.horizontal, Theme.Spacing.l)
                            .padding(.top, Theme.Spacing.xl)
                            .padding(.bottom, Theme.Spacing.l)

                        HairlineDivider()

                        HStack(spacing: 0) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("INCOME").microLabel()
                                Text(Money.format(store.dashboard?.monthlyIncome ?? 0))
                                    .font(FFFont.display(22))
                                    .foregroundStyle(Theme.Palette.income)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, Theme.Spacing.l)
                            .padding(.horizontal, Theme.Spacing.l)

                            Rectangle().fill(Theme.Palette.hairline).frame(width: 0.5)

                            VStack(alignment: .leading, spacing: 4) {
                                Text("EXPENSES").microLabel()
                                Text(Money.format(store.dashboard?.monthlyExpense ?? 0))
                                    .font(FFFont.display(22))
                                    .foregroundStyle(Theme.Palette.expense)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, Theme.Spacing.l)
                            .padding(.horizontal, Theme.Spacing.l)
                        }

                        HairlineDivider()

                        quickActions
                            .padding(.horizontal, Theme.Spacing.l)
                            .padding(.vertical, Theme.Spacing.m)

                        HairlineDivider()

                        insights
                            .padding(.horizontal, Theme.Spacing.l)
                            .padding(.vertical, Theme.Spacing.xl)

                        HairlineDivider()

                        recent
                            .padding(.horizontal, Theme.Spacing.l)
                            .padding(.top, Theme.Spacing.xl)
                            .padding(.bottom, Theme.Spacing.xxl)
                    }
                }
            }
            .task { await store.refreshAll() }
            .refreshable { await store.refreshAll() }
            .navigationDestination(isPresented: $showBalanceDetail) {
                BalanceDetailView()
            }
            .sheet(item: $editing) { t in
                EditTransactionSheet(transaction: t)
            }
            .sheet(isPresented: $showingAddTransaction) {
                AddTransactionView()
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var quickActions: some View {
        HStack(spacing: Theme.Spacing.s) {
            quickActionButton(
                icon: "arrow.up.circle.fill",
                label: "INCOME",
                color: Theme.Palette.income
            ) { showingAddTransaction = true }

            quickActionButton(
                icon: "arrow.down.circle.fill",
                label: "EXPENSE",
                color: Theme.Palette.expense
            ) { showingAddTransaction = true }

            quickActionButton(
                icon: "chart.bar.fill",
                label: "REPORT",
                color: Theme.Palette.textMuted
            ) { showBalanceDetail = true }
        }
    }

    private func quickActionButton(
        icon: String,
        label: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundStyle(color)
                Text(label)
                    .font(FFFont.mono(10, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(Theme.Palette.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(Theme.Palette.surfaceHi)
            .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
    }

    private var header: some View {
        VStack(alignment: .center, spacing: Theme.Spacing.s) {
            Text(TimeOfDay.greeting()).microLabel()
            Button {
                showBalanceDetail = true
            } label: {
                Text(Money.format(store.dashboard?.balance ?? 0))
                    .font(FFFont.display(48, weight: .regular))
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }
            .buttonStyle(.plain)
            Text("TOTAL LIQUID ASSETS").microLabel()
        }
        .frame(maxWidth: .infinity)
    }

    private var insights: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            SectionHeader(title: "Insights", action: ("View Report", { showBalanceDetail = true }))

            insightRow(
                title: "Spending Velocity",
                subtitle: velocitySubtitle,
                trailing: AnyView(sparkView)
            )

            HairlineDivider()

            insightRow(
                title: "Savings Rate",
                subtitle: savingsSubtitle,
                trailing: AnyView(
                    Text(savingsRateText)
                        .font(FFFont.display(22))
                        .foregroundStyle(Theme.Palette.textPrimary)
                )
            )

            HairlineDivider()

            insightRow(
                title: "Next Milestone",
                subtitle: milestoneSubtitle,
                trailing: AnyView(
                    Text(milestoneAmount)
                        .font(FFFont.display(22))
                        .foregroundStyle(Theme.Palette.textPrimary)
                )
            )
        }
    }

    private func insightRow(title: String, subtitle: String, trailing: AnyView) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title.uppercased())
                    .font(FFFont.ui(13, weight: .semibold))
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .tracking(0.4)
                Text(subtitle)
                    .font(FFFont.mono(10))
                    .foregroundStyle(Theme.Palette.textMuted)
                    .tracking(1.0)
            }
            Spacer()
            trailing
        }
        .padding(.vertical, Theme.Spacing.m)
    }

    private var sparkView: some View {
        let values = store.dashboard?.spark ?? []
        return Chart {
            ForEach(Array(values.enumerated()), id: \.offset) { idx, pt in
                BarMark(
                    x: .value("Day", idx),
                    y: .value("Spent", pt.total)
                )
                .foregroundStyle(Theme.Palette.textPrimary)
                .cornerRadius(0)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(width: 110, height: 34)
    }

    private var velocitySubtitle: String {
        guard let pct = store.dashboard?.weekDeltaPct else { return "Insufficient history" }
        let sign = pct >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.1f", pct * 100))% VS LAST WEEK"
    }

    private var savingsRateText: String {
        let r = store.dashboard?.savingsRate ?? 0
        return "\(Int(round(r * 100)))%"
    }

    private var savingsSubtitle: String {
        "INCOME · EXPENSES THIS MONTH"
    }

    private var milestoneAmount: String {
        let s = store.dashboard?.monthlySavings ?? 0
        let target: Double = 50_000
        let remaining = max(target - s, 0)
        return Money.format(remaining)
    }

    private var milestoneSubtitle: String {
        "REMAINING TO $50K"
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            SectionHeader(title: "Recent", action: nil)
            VStack(spacing: 0) {
                ForEach(store.dashboard?.recent ?? []) { t in
                    Button {
                        editing = t
                    } label: {
                        TransactionRow(transaction: t, category: store.categoryById[t.categoryId])
                    }
                    .buttonStyle(.plain)
                    HairlineDivider()
                }
            }
            .background(Theme.Palette.surface)
            .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
        }
    }
}
