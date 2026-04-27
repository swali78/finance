import SwiftUI

enum RootTab: Int, CaseIterable, Identifiable {
    case home, ledger, add, insights, settings
    var id: Int { rawValue }

    var systemIcon: String {
        switch self {
        case .home:     return "house"
        case .ledger:   return "list.bullet.rectangle"
        case .add:      return "plus"
        case .insights: return "chart.line.uptrend.xyaxis"
        case .settings: return "gearshape"
        }
    }

    var label: String {
        switch self {
        case .home:     return "HOME"
        case .ledger:   return "LEDGER"
        case .add:      return "ADD"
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
                addButton
                tabButton(.insights)
                tabButton(.settings)
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.top, 10)
            .padding(.bottom, Theme.Spacing.s)
            .background(Theme.Palette.background)
        }
    }

    private func tabButton(_ tab: RootTab) -> some View {
        let isSelected = selected == tab
        return Button {
            selected = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.systemIcon)
                    .font(.system(size: 18, weight: .regular))
                Text(tab.label)
                    .font(FFFont.mono(9, weight: .semibold))
                    .tracking(1.2)
            }
            .foregroundStyle(isSelected ? Theme.Palette.textPrimary : Theme.Palette.textDim)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var addButton: some View {
        Button(action: onAdd) {
            ZStack {
                Rectangle().fill(Color.white)
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.black)
            }
            .frame(width: 56, height: 48)
            .offset(y: -8)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }
}
