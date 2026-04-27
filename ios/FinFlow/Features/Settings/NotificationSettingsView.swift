import SwiftUI
import UserNotifications

struct NotificationSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AuthStore.self) private var auth

    @State private var budgetAlerts = true
    @State private var recurringReminders = true
    @State private var goalMilestones = true
    @State private var weeklySummary = false

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
                    }
                    Spacer()
                    Text("NOTIFICATIONS").font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
                    Spacer()
                    Image(systemName: "xmark").opacity(0)
                }
                .padding(Theme.Spacing.l)
                HairlineDivider()

                ScrollView {
                    VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                        Text("ALERTS")
                            .microLabel()
                            .padding(.horizontal, Theme.Spacing.l)
                            .padding(.top, Theme.Spacing.m)

                        VStack(spacing: 0) {
                            notificationToggle(
                                title: "Budget Alerts",
                                subtitle: "WARN WHEN APPROACHING LIMITS",
                                isOn: $budgetAlerts
                            )
                            HairlineDivider()
                            notificationToggle(
                                title: "Recurring Reminders",
                                subtitle: "NOTIFY BEFORE AUTO-PAYMENT",
                                isOn: $recurringReminders
                            )
                            HairlineDivider()
                            notificationToggle(
                                title: "Goal Milestones",
                                subtitle: "CELEBRATE ACHIEVEMENTS",
                                isOn: $goalMilestones
                            )
                            HairlineDivider()
                            notificationToggle(
                                title: "Weekly Summary",
                                subtitle: "SPENDING RECAP EVERY SUNDAY",
                                isOn: $weeklySummary
                            )
                        }
                        .background(Theme.Palette.surface)
                        .overlay(Rectangle().stroke(Theme.Palette.hairline, lineWidth: 0.5))
                        .padding(.horizontal, Theme.Spacing.l)
                    }
                }
            }
        }
        .task {
            loadSettings()
        }
        .onChange(of: budgetAlerts) { _, _ in saveSettings() }
        .onChange(of: recurringReminders) { _, _ in saveSettings() }
        .onChange(of: goalMilestones) { _, _ in saveSettings() }
        .onChange(of: weeklySummary) { _, _ in saveSettings() }
    }

    private func notificationToggle(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(FFFont.ui(14, weight: .semibold))
                    .foregroundStyle(Theme.Palette.textPrimary)
                Text(subtitle).microLabel()
            }
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(.white)
        }
        .padding(Theme.Spacing.l)
    }

    private func loadSettings() {
        // Load from user preferences when available
    }

    private func saveSettings() {
        // Save to backend when available
        // For now, request notification permission if enabling any
        if budgetAlerts || recurringReminders || goalMilestones || weeklySummary {
            Task {
                try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
            }
        }
    }
}