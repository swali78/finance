import SwiftUI

enum RootTab: Int, CaseIterable, Identifiable {
    case home, ledger, calendar, insights, settings
    var id: Int { rawValue }

    var systemIcon: String {
        switch self {
        case .home:     return "house.fill"
        case .ledger:   return "list.bullet.rectangle.fill"
        case .calendar: return "calendar"
        case .insights: return "chart.line.uptrend.xyaxis"
        case .settings: return "gearshape.fill"
        }
    }

    var label: String {
        switch self {
        case .home:     return "HOME"
        case .ledger:   return "LEDGER"
        case .calendar: return "CALENDAR"
        case .insights: return "INSIGHTS"
        case .settings: return "SETTINGS"
        }
    }
}

struct BottomTabBar: View {
    @Binding var selected: RootTab
    var onAdd: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HairlineDivider()
            HStack(spacing: 0) {
                tabButton(.home)
                tabButton(.ledger)
                tabButton(.calendar)
                tabButton(.insights)
                tabButton(.settings)
            }
            .padding(.horizontal, Theme.Spacing.s)
            .padding(.top, 10)
            .padding(.bottom, Theme.Spacing.s)
            .background(Theme.Palette.background)
        }
    }

    private func tabButton(_ tab: RootTab) -> some View {
        let isSelected = selected == tab
        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                selected = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.systemIcon)
                    .font(.system(size: 17, weight: .regular))
                    .scaleEffect(isSelected ? 1.05 : 1.0)
                Text(tab.label)
                    .font(FFFont.mono(8, weight: .semibold))
                    .tracking(1.2)
                    .opacity(isSelected ? 1 : 0.7)

                Circle()
                    .fill(Theme.Palette.accent)
                    .frame(width: 4, height: 4)
                    .opacity(isSelected ? 1 : 0)
                    .scaleEffect(isSelected ? 1 : 0.1)
            }
            .foregroundStyle(isSelected ? Theme.Palette.textPrimary : Theme.Palette.textDim)
            .frame(maxWidth: .infinity)
            .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isSelected)
        }
        .buttonStyle(.plain)
    }
}
