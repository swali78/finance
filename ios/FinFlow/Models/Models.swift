import Foundation

struct UserProfile: Codable, Identifiable, Equatable {
    struct Preferences: Codable, Equatable {
        var biometricEnabled: Bool
        var hapticsEnabled: Bool
        var refreshIntervalMinutes: Int
        var darkModeEnabled: Bool
        var notificationsEnabled: Bool
    }

    let id: String
    var email: String
    var name: String
    var baseCurrency: String
    var taxJurisdiction: String
    var preferences: Preferences
}

enum TransactionType: String, Codable, CaseIterable {
    case income
    case expense
}

enum AccountType: String, Codable, CaseIterable {
    case checking
    case savings
    case creditCard
    case cash
    case investment
    case other
}

struct Account: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var type: AccountType
    var balance: Double
    var currency: String
    var isArchived: Bool
    var icon: String
    var color: String
}

struct Transaction: Identifiable, Codable, Equatable {
    let id: String
    var type: TransactionType
    var amount: Double
    var categoryId: String
    var date: Date
    var note: String
    var accountId: String
    var recurringRuleId: String?
    var goalId: String?
    var tags: [String]
    var currency: String
    var exchangeRate: Double?
    var createdAt: Date?
    var updatedAt: Date?
}

struct Category: Identifiable, Codable, Equatable, Hashable {
    let id: String
    var name: String
    var kind: TransactionType
    var icon: String
    var isSystem: Bool
    var archived: Bool
}

struct Budget: Identifiable, Codable, Equatable {
    let id: String
    var categoryId: String
    var monthlyLimit: Double
    var rollover: Bool
}

struct BudgetStatusItem: Identifiable, Codable, Equatable {
    enum Status: String, Codable { case ok, warn, over }

    let id: String
    let categoryId: String
    let monthlyLimit: Double
    let spent: Double
    let remaining: Double
    let ratio: Double
    let status: Status
}

struct BudgetStatusResponse: Codable {
    let month: Date
    let items: [BudgetStatusItem]
}

struct Goal: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var targetAmount: Double
    var currentAmount: Double
    var targetDate: Date?
    var note: String
    var archived: Bool
    var progress: Double
}

struct RecurringRule: Identifiable, Codable, Equatable {
    enum Cadence: String, Codable, CaseIterable {
        case daily, weekly, biweekly, monthly, yearly
    }

    let id: String
    var name: String
    var type: TransactionType
    var amount: Double
    var categoryId: String
    var accountId: String
    var note: String
    var cadence: Cadence
    var anchorDate: Date
    var nextRunAt: Date
    var lastRunAt: Date?
    var active: Bool
}

struct Tag: Identifiable, Codable, Equatable, Hashable {
    let id: String
    var name: String
    var color: String
}

struct NotificationSettings: Codable, Equatable {
    var budgetAlerts: Bool
    var recurringReminders: Bool
    var goalMilestones: Bool
    var weeklySummary: Bool
}

// MARK: - Insights

struct DashboardInsights: Codable {
    struct SparkPoint: Codable, Identifiable {
        var id: String { date }
        let date: String
        let total: Double
    }

    let balance: Double
    let monthlyIncome: Double
    let monthlyExpense: Double
    let monthlySavings: Double
    let savingsRate: Double
    let weekDeltaPct: Double?
    let spark: [SparkPoint]
    let recent: [Transaction]
}

struct MonthlyInsights: Codable {
    struct Totals: Codable { let income: Double; let expense: Double }
    struct CashFlowPoint: Codable, Identifiable {
        var id: String { month }
        let month: String
        let income: Double
        let expense: Double
    }
    struct AllocationItem: Codable, Identifiable {
        var id: String { categoryId }
        let categoryId: String
        let categoryName: String
        let amount: Double
        let count: Int
        let share: Double
    }
    struct Anomaly: Codable, Identifiable {
        var id: String { categoryId }
        let categoryId: String
        let categoryName: String
        let amount: Double
        let average: Double
        let deltaPct: Double
    }

    let month: String
    let totals: Totals
    let deltaPct: Double?
    let cashFlow: [CashFlowPoint]
    let allocation: [AllocationItem]
    let anomalies: [Anomaly]
}

// MARK: - List responses

struct ListResponse<T: Codable>: Codable { let items: [T] }

struct PagedResponse<T: Codable>: Codable {
    let items: [T]
    let nextCursor: String?
}
