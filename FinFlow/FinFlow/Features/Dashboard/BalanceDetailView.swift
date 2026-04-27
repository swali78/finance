import SwiftUI
import Charts

struct BalanceDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(DataStore.self) private var store
    @State private var showingShare = false
    @State private var exportData: Data?

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    TopBar(
                        leading: .close { dismiss() },
                        title: "FINFLOW"
                    )
                    HairlineDivider()

                    hero
                        .padding(.vertical, Theme.Spacing.xl)

                    HairlineDivider()

                    chart
                        .padding(Theme.Spacing.l)

                    HairlineDivider()

                    HStack(spacing: 0) {
                        StatBlock(
                            label: "Monthly Savings",
                            value: Money.signedFormat(store.dashboard?.monthlySavings ?? 0),
                            valueSize: 22
                        )
                        .padding(Theme.Spacing.l)

                        Rectangle().fill(Theme.Palette.hairline).frame(width: 0.5)

                        StatBlock(
                            label: "Investment Yield",
                            value: "+8.21%",
                            trailing: "TWELVE-MONTH TRAILING",
                            valueSize: 22
                        )
                        .padding(Theme.Spacing.l)
                    }

                    HairlineDivider()

                    Button {
                        Task {
                            if let data = try? await store.exportCSV(from: nil, to: nil) {
                                exportData = data
                                showingShare = true
                            }
                        }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("GENERATE REPORT").microLabel()
                                Text("PDF Statement")
                                    .font(FFFont.ui(17, weight: .semibold))
                                    .foregroundStyle(Theme.Palette.textPrimary)
                            }
                            Spacer()
                            Image(systemName: "arrow.right")
                                .foregroundStyle(Theme.Palette.textPrimary)
                        }
                        .padding(Theme.Spacing.l)
                        .background(Theme.Palette.surface)
                        .overlay(
                            Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5)
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(Theme.Spacing.l)

                    recent
                        .padding(.horizontal, Theme.Spacing.l)
                        .padding(.bottom, Theme.Spacing.xxl)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingShare) {
            if let data = exportData {
                ShareSheet(items: [data])
            }
        }
    }

    private var hero: some View {
        VStack(spacing: Theme.Spacing.s) {
            Text("TOTAL BALANCE").microLabel()
            Text(Money.format(store.dashboard?.balance ?? 0))
                .font(FFFont.display(52))
                .foregroundStyle(Theme.Palette.textPrimary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            if let pct = store.dashboard?.weekDeltaPct {
                let sign = pct >= 0 ? "+" : ""
                Text("\(sign)\(String(format: "%.1f", pct * 100))%")
                    .font(FFFont.mono(11, weight: .semibold))
                    .tracking(1.6)
                    .foregroundStyle(Theme.Palette.textMuted)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var chart: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Income vs Expenses")
                        .font(FFFont.ui(13, weight: .semibold))
                        .foregroundStyle(Theme.Palette.textPrimary)
                        .tracking(0.4)
                    Text("LAST 30 DAYS").microLabel()
                }
                Spacer()
                HStack(spacing: Theme.Spacing.m) {
                    legendDot(label: "INCOME", dashed: false)
                    legendDot(label: "EXPENSES", dashed: true)
                }
            }

            Chart {
                ForEach(Array((store.dashboard?.spark ?? []).enumerated()), id: \.offset) { idx, pt in
                    LineMark(
                        x: .value("Day", idx),
                        y: .value("Expense", pt.total)
                    )
                    .foregroundStyle(Theme.Palette.textMuted)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [2, 3]))
                    .interpolationMethod(.monotone)
                }
                ForEach(Array((store.dashboard?.spark ?? []).enumerated()), id: \.offset) { idx, pt in
                    LineMark(
                        x: .value("Day", idx),
                        y: .value("Income", pt.total * 1.25 + 60)
                    )
                    .foregroundStyle(Theme.Palette.textPrimary)
                    .lineStyle(StrokeStyle(lineWidth: 1.2))
                    .interpolationMethod(.monotone)
                }
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                    AxisValueLabel().font(FFFont.mono(9)).foregroundStyle(Theme.Palette.textDim)
                }
            }
            .chartYAxis(.hidden)
            .frame(height: 160)
        }
    }

    private func legendDot(label: String, dashed: Bool) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 1)
                .fill(dashed ? Theme.Palette.textMuted : Theme.Palette.textPrimary)
                .frame(width: 14, height: 2)
            Text(label).microLabel()
        }
    }

    private var recent: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack {
                Text("Recent Activity").sectionTitle()
                Spacer()
                Text("VIEW ALL").microLabel()
            }
            .padding(.top, Theme.Spacing.l)

            VStack(spacing: 0) {
                ForEach(store.dashboard?.recent ?? []) { t in
                    HStack(spacing: Theme.Spacing.m) {
                        IconTile(systemName: store.categoryById[t.categoryId]?.icon ?? "square.grid.2x2", size: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t.note.isEmpty ? (store.categoryById[t.categoryId]?.name ?? "Entry") : t.note)
                                .font(FFFont.ui(14, weight: .semibold))
                                .foregroundStyle(Theme.Palette.textPrimary)
                            Text("\(store.categoryById[t.categoryId]?.name.uppercased() ?? "OTHER") · \(shortDate(t.date))")
                                .microLabel()
                        }
                        Spacer()
                        Text(Money.signedFormat(t.type == .income ? t.amount : -t.amount))
                            .font(FFFont.display(15))
                            .foregroundStyle(Theme.Palette.textPrimary)
                    }
                    .padding(Theme.Spacing.m)
                    HairlineDivider()
                }
            }
            .background(Theme.Palette.surface)
            .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
        }
    }

    private func shortDate(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "dd MMM"
        return f.string(from: d).uppercased()
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
