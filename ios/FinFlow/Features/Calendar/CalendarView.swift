import SwiftUI

struct CalendarView: View {
    @Environment(DataStore.self) private var store
    @State private var currentMonth = Date()
    @State private var selectedDate = Date()
    @State private var transactionsForSelectedDate: [Transaction] = []

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 1), count: 7)

    var body: some View {
        ZStack {
            Theme.Palette.background.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                monthSelector
                weekdayHeader
                calendarGrid
                HairlineDivider()
                transactionsList
            }
        }
        .task {
            await fetchTransactionsForMonth()
        }
        .onChange(of: selectedDate) { _, _ in
            updateTransactionsForSelectedDate()
        }
        .onChange(of: currentMonth) { _, _ in
            Task { await fetchTransactionsForMonth() }
        }
    }

    private var header: some View {
        HStack {
            Button { } label: {
                Image(systemName: "xmark").foregroundStyle(Theme.Palette.textPrimary)
            }
            Spacer()
            Text("CALENDAR").font(FFFont.mono(11, weight: .semibold)).tracking(3.0)
            Spacer()
            Button { } label: {
                Image(systemName: "plus").foregroundStyle(Theme.Palette.textPrimary)
            }
        }
        .padding(Theme.Spacing.l)
    }

    private var monthSelector: some View {
        HStack {
            Button {
                currentMonth = calendar.date(byAdding: .month, value: -1, to: currentMonth) ?? currentMonth
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Palette.textPrimary)
            }

            Spacer()

            Text(monthYearString)
                .font(FFFont.ui(16, weight: .semibold))
                .foregroundStyle(Theme.Palette.textPrimary)

            Spacer()

            Button {
                currentMonth = calendar.date(byAdding: .month, value: 1, to: currentMonth) ?? currentMonth
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Palette.textPrimary)
            }
        }
        .padding(.horizontal, Theme.Spacing.l)
        .padding(.vertical, Theme.Spacing.m)
    }

    private var weekdayHeader: some View {
        HStack(spacing: 1) {
            ForEach(["S", "M", "T", "W", "T", "F", "S"], id: \.self) { day in
                Text(day)
                    .font(FFFont.mono(10, weight: .semibold))
                    .foregroundStyle(Theme.Palette.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.s)
            }
        }
        .padding(.horizontal, Theme.Spacing.s)
    }

    private var calendarGrid: some View {
        let days = generateDaysInMonth()
        return LazyVGrid(columns: columns, spacing: 1) {
            ForEach(days, id: \.self) { day in
                if let date = day {
                    dayCell(date: date)
                } else {
                    Color.clear.frame(height: 40)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.s)
    }

    private func dayCell(date: Date) -> some View {
        let isToday = calendar.isDateInToday(date)
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let hasTransactions = transactionDates.contains { calendar.isDate($0, inSameDayAs: date) }
        let dayTotal = totalForDate(date)

        return Button {
            selectedDate = date
        } label: {
            VStack(spacing: 2) {
                Text("\(calendar.component(.day, from: date))")
                    .font(FFFont.mono(12, weight: isToday ? .bold : .regular))
                    .foregroundStyle(isSelected ? .black : Theme.Palette.textPrimary)
                    .frame(width: 28, height: 28)
                    .background(
                        Circle()
                            .fill(isSelected ? Color.white : (isToday ? Theme.Palette.surfaceHi : Color.clear))
                    )

                if hasTransactions {
                    Circle()
                        .fill(isSelected ? Color.black : Theme.Palette.accent)
                        .frame(width: 4, height: 4)
                }
            }
            .frame(height: 44)
        }
        .buttonStyle(.plain)
    }

    private var transactionsList: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            Text(selectedDateString)
                .font(FFFont.mono(10, weight: .semibold))
                .foregroundStyle(Theme.Palette.textMuted)
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.top, Theme.Spacing.m)

            if transactionsForSelectedDate.isEmpty {
                Text("NO TRANSACTIONS").microLabel()
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, Theme.Spacing.xl)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(transactionsForSelectedDate) { t in
                            TransactionRow(transaction: t, category: store.categoryById[t.categoryId])
                            HairlineDivider()
                        }
                    }
                }
            }
        }
    }

    private var monthYearString: String {
        let f = DateFormatter()
        f.dateFormat = "MMMM yyyy"
        return f.string(from: currentMonth).uppercased()
    }

    private var selectedDateString: String {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMMM d"
        return f.string(from: selectedDate).uppercased()
    }

    private var transactionDates: [Date] {
        Array(Set(store.transactions.map { calendar.startOfDay(for: $0.date) }))
    }

    private func generateDaysInMonth() -> [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: currentMonth),
              let firstOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth)) else {
            return []
        }

        let firstWeekday = calendar.component(.weekday, from: firstOfMonth)
        let leadingEmptyDays = firstWeekday - 1

        var days: [Date?] = Array(repeating: nil, count: leadingEmptyDays)

        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstOfMonth) {
                days.append(date)
            }
        }

        return days
    }

    private func fetchTransactionsForMonth() async {
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth))!
        let endOfMonth = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startOfMonth)!

        await store.refreshTransactions(reset: true, filter: TransactionFilter(from: startOfMonth, to: endOfMonth))
        updateTransactionsForSelectedDate()
    }

    private func updateTransactionsForSelectedDate() {
        transactionsForSelectedDate = store.transactions.filter {
            calendar.isDate($0.date, inSameDayAs: selectedDate)
        }.sorted { $0.date > $1.date }
    }

    private func totalForDate(_ date: Date) -> Double {
        store.transactions
            .filter { calendar.isDate($0.date, inSameDayAs: date) && $0.type == .expense }
            .reduce(0) { $0 + $1.amount }
    }
}