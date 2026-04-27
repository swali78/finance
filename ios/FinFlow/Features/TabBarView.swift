import SwiftUI

struct TabBarView: View {
    @State private var selectedTab: RootTab = .home
    @State private var showingAddTransaction = false

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                tabContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                BottomTabBar(selected: $selectedTab, onAdd: { showingAddTransaction = true })
            }
        }
        .sheet(isPresented: $showingAddTransaction) {
            AddTransactionView()
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .home:
            DashboardView()
        case .ledger:
            LedgerView()
        case .calendar:
            SettingsView()
        case .insights:
            AnalyticsView()
        case .settings:
            SettingsView()
        }
    }
}
