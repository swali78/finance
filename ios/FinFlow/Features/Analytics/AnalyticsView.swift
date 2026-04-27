import SwiftUI
import Charts

struct AnalyticsView: View {
    @Environment(DataStore.self) private var store
    @State private var currentMonth: String = AnalyticsView.thisMonth()

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Palette.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        TopBar(leading: .menu, title: "FINFLOW")
                        HairlineDivider()

                        hero.padding(.vertical, Theme.Spacing.xl)

                        HairlineDivider()

                        cashFlowSection
                            .padding(Theme.Spacing.l)

                        HairlineDivider()

                        allocationSection
                            .padding(Theme.Spacing.l)

                        HairlineDivider()

                        anomaliesSection
                            .padding(Theme.Spacing.l)

                        HairlineDivider()

                        reserveSection
                            .padding(Theme.Spacing.l)
                    }
                    .padding(.bottom, Theme.Spacing.xxl)
                }
            }
            .task { await store.refreshMonthly(month: currentMonth) }
            .refreshable { await store.refreshMonthly(month: currentMonth) }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var hero: some View {
        VStack(spacing: Theme.Spacing.s) {
            Text("TOTAL SPENDING · \(currentMonthLabel)").microLabel()
            Text(Money.format(store.monthly?.totals.expense ?? 0))
                .font(FFFont.display(52))
                .foregroundStyle(Theme.Palette.textPrimary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            if let delta = store.monthly?.deltaPct {
                let sign = delta >= 0 ? "+" : ""
                let color: Color = delta > 0 ? Theme.Palette.expense : Theme.Palette.income
                Text("\(sign)\(String(format: "%.1f", delta * 100))% VS LAST MONTH")
                    .font(FFFont.mono(10, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(color)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var cashFlowSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cash Flow").sectionTitle()
                    Text("SIX-MONTH PROGRESSION").microLabel()
                }
                Spacer()
                HStack(spacing: Theme.Spacing.m) {
                    legend("IN", dashed: false)
                    legend("OUT", dashed: true)
                }
            }

            Chart {
                ForEach(store.monthly?.cashFlow ?? []) { pt in
                    BarMark(
                        x: .value("Month", shortMonth(pt.month)),
                        y: .value("In", pt.income)
                    )
                    .foregroundStyle(Theme.Palette.income.opacity(0.8))
                    .position(by: .value("Kind", "In"))
                    BarMark(
                        x: .value("Month", shortMonth(pt.month)),
                        y: .value("Out", pt.expense)
                    )
                    .foregroundStyle(Theme.Palette.expense.opacity(0.7))
                    .position(by: .value("Kind", "Out"))
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel().font(FFFont.mono(9)).foregroundStyle(Theme.Palette.textDim)
                }
            }
            .chartYAxis(.hidden)
            .frame(height: 160)
        }
    }

    private func legend(_ label: String, dashed: Bool) -> some View {
        HStack(spacing: 6) {
            Rectangle()
                .fill(dashed ? Theme.Palette.textMuted : Theme.Palette.textPrimary)
                .frame(width: 10, height: 8)
            Text(label).microLabel()
        }
    }

    private var allocationSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            Text("Allocation").sectionTitle()
            VStack(spacing: Theme.Spacing.m) {
                ForEach(store.monthly?.allocation ?? []) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(item.categoryName.uppercased())
                                .font(FFFont.ui(13, weight: .semibold))
                                .tracking(0.4)
                                .foregroundStyle(Theme.Palette.textPrimary)
                            Spacer()
                            Text("\(Int(round(item.share * 100)))%")
                                .font(FFFont.mono(11, weight: .semibold))
                                .tracking(1.2)
                                .foregroundStyle(Theme.Palette.textMuted)
                        }
                        ProgressBarLine(progress: item.share)
                    }
                }
            }
        }
    }

    private var anomaliesSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack {
                Text("Anomaly Detected").sectionTitle()
                Spacer()
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(Theme.Palette.textPrimary)
            }
            if let items = store.monthly?.anomalies, !items.isEmpty {
                ForEach(items) { a in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(a.categoryName)
                                .font(FFFont.ui(15, weight: .semibold))
                                .foregroundStyle(Theme.Palette.textPrimary)
                            Text("\(Int(round(a.deltaPct * 100)))% vs 6-month avg")
                                .microLabel()
                        }
                        Spacer()
                        Text(Money.format(a.amount))
                            .font(FFFont.display(17))
                            .foregroundStyle(Theme.Palette.textPrimary)
                    }
                    .padding(Theme.Spacing.m)
                    .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
                }
            } else {
                Text("NO ANOMALIES THIS PERIOD").microLabel()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(Theme.Spacing.m)
                    .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
            }
        }
    }

    private var reserveSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Text("CAPITAL RESERVE").microLabel()
                Text("Q4 Target")
                    .font(FFFont.ui(17, weight: .semibold))
                    .foregroundStyle(Theme.Palette.textPrimary)
                let target = store.goals.first?.targetAmount ?? 50_000
                let current = store.goals.first?.currentAmount ?? 0
                Text("\(Money.format(current)) / \(Money.format(target))")
                    .font(FFFont.mono(11, weight: .semibold))
                    .tracking(1.2)
                    .foregroundStyle(Theme.Palette.textMuted)
            }
            Spacer()
            ProgressRing(
                progress: store.goals.first?.progress ?? 0,
                size: 96,
                label: "\(Int(round((store.goals.first?.progress ?? 0) * 100)))%"
            )
        }
    }

    private static func thisMonth() -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM"
        return f.string(from: Date())
    }

    private var currentMonthLabel: String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM"
        if let d = f.date(from: currentMonth) {
            let o = DateFormatter(); o.dateFormat = "MMMM"
            return o.string(from: d).uppercased()
        }
        return currentMonth.uppercased()
    }

    private func shortMonth(_ ym: String) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM"
        guard let d = f.date(from: ym) else { return ym }
        let o = DateFormatter(); o.dateFormat = "MMM"
        return o.string(from: d).uppercased()
    }
}
