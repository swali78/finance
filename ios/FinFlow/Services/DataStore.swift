import Foundation
import SwiftUI

@MainActor
@Observable
final class DataStore {
    var categories: [Category] = []
    var transactions: [Transaction] = []
    var accounts: [Account] = []
    var tags: [Tag] = []
    var nextCursor: String?
    var dashboard: DashboardInsights?
    var monthly: MonthlyInsights?
    var budgets: [Budget] = []
    var budgetStatus: [BudgetStatusItem] = []
    var goals: [Goal] = []
    var recurring: [RecurringRule] = []
    var selectedDate: Date = Date()

    var isLoading = false
    /// Legacy single-error slot. Prefer `errors[scope]` for new code.
    var lastError: String?
    /// Scoped error storage keyed by a caller-provided scope (e.g. "category.create").
    var errors: [String: String] = [:]

    private let api: APIClient
    private let local: LocalStore?
    private(set) var isDemo = false
    private var nextDemoId = 100

    // Services for domain-specific operations
    private let categoryService: CategoryService
    private let transactionService: TransactionService
    private let budgetService: BudgetService

    /// Injected by AppEnvironment so DataStore can emit toasts without depending on SwiftUI.
    weak var toast: ToastManager?

    init(api: APIClient, local: LocalStore? = nil) {
        self.api = api
        self.local = local

        // Initialize services
        self.categoryService = CategoryService(api: api, local: local)
        self.transactionService = TransactionService(api: api, local: local)
        self.budgetService = BudgetService(api: api, local: local)

        // Hydrate from cache so the UI has something to render before the first fetch.
        if let local {
            let cachedCats = local.loadCategories()
            if !cachedCats.isEmpty { self.categories = cachedCats }
            let cachedTxs = local.loadTransactions()
            if !cachedTxs.isEmpty { self.transactions = cachedTxs }
            let cachedBudgets = local.loadBudgets()
            if !cachedBudgets.isEmpty { self.budgets = cachedBudgets }
        }

        // Wire service callbacks to scoped error handling
        setupServiceCallbacks()
    }

    private func setupServiceCallbacks() {
        categoryService.onError = { [weak self] scope, error in
            self?.record(scope, error)
        }
        categoryService.onSuccess = { [weak self] scope in
            self?.clearError(scope)
        }
    }

    func setError(_ scope: String, _ message: String?) {
        if let message {
            errors[scope] = message
            lastError = message
        } else {
            errors.removeValue(forKey: scope)
        }
    }

    func clearError(_ scope: String) { errors.removeValue(forKey: scope) }

    private func record(_ scope: String, _ error: Error) {
        let message = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        setError(scope, message)
    }

    private func demoId() -> String {
        nextDemoId += 1
        return "demo-\(nextDemoId)"
    }

    func reset() {
        categories = []
        transactions = []
        accounts = []
        tags = []
        dashboard = nil
        monthly = nil
        budgets = []
        budgetStatus = []
        goals = []
        recurring = []
        nextCursor = nil
        errors.removeAll()
        lastError = nil
        local?.clearAll()
    }

    var categoryById: [String: Category] {
        Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
    }

    var accountById: [String: Account] {
        Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, $0) })
    }

    var tagById: [String: Tag] {
        Dictionary(uniqueKeysWithValues: tags.map { ($0.id, $0) })
    }

    // MARK: - Demo seed

    func seedDemo() {
        isDemo = true

        let cal = Calendar.current
        let now = Date()
        func daysAgo(_ d: Int) -> Date { cal.date(byAdding: .day, value: -d, to: now)! }

        categories = [
            Category(id: "cat-salary", name: "Salary", kind: .income, icon: "banknote.fill", isSystem: true, archived: false),
            Category(id: "cat-freelance", name: "Freelance", kind: .income, icon: "laptopcomputer", isSystem: false, archived: false),
            Category(id: "cat-food", name: "Food & Dining", kind: .expense, icon: "fork.knife", isSystem: true, archived: false),
            Category(id: "cat-transport", name: "Transport", kind: .expense, icon: "car.fill", isSystem: true, archived: false),
            Category(id: "cat-shopping", name: "Shopping", kind: .expense, icon: "bag.fill", isSystem: true, archived: false),
            Category(id: "cat-bills", name: "Bills & Utilities", kind: .expense, icon: "bolt.fill", isSystem: true, archived: false),
            Category(id: "cat-health", name: "Health", kind: .expense, icon: "heart.fill", isSystem: false, archived: false),
            Category(id: "cat-entertainment", name: "Entertainment", kind: .expense, icon: "tv.fill", isSystem: false, archived: false),
            Category(id: "cat-invest", name: "Investments", kind: .income, icon: "chart.line.uptrend.xyaxis", isSystem: false, archived: false),
        ]

        accounts = [
            Account(id: "acc-main", name: "Main Checking", type: .checking, balance: 12480.50, currency: "USD", isArchived: false, icon: "building.columns.fill", color: "#FFFFFF"),
            Account(id: "acc-savings", name: "Savings", type: .savings, balance: 34200.00, currency: "USD", isArchived: false, icon: "banknote.fill", color: "#4CAF50"),
            Account(id: "acc-credit", name: "Credit Card", type: .creditCard, balance: -1240.30, currency: "USD", isArchived: false, icon: "creditcard.fill", color: "#FF5722"),
        ]

        tags = [
            Tag(id: "tag-work", name: "Work", color: "#2196F3"),
            Tag(id: "tag-personal", name: "Personal", color: "#9C27B0"),
            Tag(id: "tag-recurring", name: "Recurring", color: "#FF9800"),
            Tag(id: "tag-travel", name: "Travel", color: "#00BCD4"),
        ]

        transactions = [
            Transaction(id: "tx-1", type: .income, amount: 5200, categoryId: "cat-salary", date: daysAgo(1), note: "Monthly salary", accountId: "acc-main", recurringRuleId: nil, goalId: nil, tags: ["tag-work", "tag-recurring"], currency: "USD", exchangeRate: nil, createdAt: daysAgo(1), updatedAt: nil),
            Transaction(id: "tx-2", type: .expense, amount: 42.50, categoryId: "cat-food", date: daysAgo(1), note: "Lunch at Sushi Bar", accountId: "acc-main", recurringRuleId: nil, goalId: nil, tags: ["tag-personal"], currency: "USD", exchangeRate: nil, createdAt: daysAgo(1), updatedAt: nil),
            Transaction(id: "tx-3", type: .expense, amount: 120.00, categoryId: "cat-shopping", date: daysAgo(2), note: "New headphones", accountId: "acc-credit", recurringRuleId: nil, goalId: nil, tags: ["tag-personal"], currency: "USD", exchangeRate: nil, createdAt: daysAgo(2), updatedAt: nil),
            Transaction(id: "tx-4", type: .expense, amount: 85.00, categoryId: "cat-bills", date: daysAgo(3), note: "Internet bill", accountId: "acc-main", recurringRuleId: nil, goalId: nil, tags: ["tag-recurring"], currency: "USD", exchangeRate: nil, createdAt: daysAgo(3), updatedAt: nil),
            Transaction(id: "tx-5", type: .expense, amount: 35.20, categoryId: "cat-transport", date: daysAgo(3), note: "Uber rides", accountId: "acc-main", recurringRuleId: nil, goalId: nil, tags: [], currency: "USD", exchangeRate: nil, createdAt: daysAgo(3), updatedAt: nil),
            Transaction(id: "tx-6", type: .income, amount: 750.00, categoryId: "cat-freelance", date: daysAgo(4), note: "UI design project", accountId: "acc-main", recurringRuleId: nil, goalId: nil, tags: ["tag-work"], currency: "USD", exchangeRate: nil, createdAt: daysAgo(4), updatedAt: nil),
            Transaction(id: "tx-7", type: .expense, amount: 28.90, categoryId: "cat-food", date: daysAgo(4), note: "Grocery store", accountId: "acc-main", recurringRuleId: nil, goalId: nil, tags: [], currency: "USD", exchangeRate: nil, createdAt: daysAgo(4), updatedAt: nil),
            Transaction(id: "tx-8", type: .expense, amount: 15.99, categoryId: "cat-entertainment", date: daysAgo(5), note: "Netflix subscription", accountId: "acc-credit", recurringRuleId: nil, goalId: nil, tags: ["tag-recurring"], currency: "USD", exchangeRate: nil, createdAt: daysAgo(5), updatedAt: nil),
            Transaction(id: "tx-9", type: .expense, amount: 65.00, categoryId: "cat-health", date: daysAgo(6), note: "Gym membership", accountId: "acc-main", recurringRuleId: nil, goalId: nil, tags: ["tag-recurring", "tag-personal"], currency: "USD", exchangeRate: nil, createdAt: daysAgo(6), updatedAt: nil),
            Transaction(id: "tx-10", type: .expense, amount: 220.00, categoryId: "cat-shopping", date: daysAgo(7), note: "Running shoes", accountId: "acc-credit", recurringRuleId: nil, goalId: nil, tags: ["tag-personal"], currency: "USD", exchangeRate: nil, createdAt: daysAgo(7), updatedAt: nil),
            Transaction(id: "tx-11", type: .income, amount: 320.00, categoryId: "cat-invest", date: daysAgo(8), note: "Dividend payout", accountId: "acc-savings", recurringRuleId: nil, goalId: nil, tags: [], currency: "USD", exchangeRate: nil, createdAt: daysAgo(8), updatedAt: nil),
            Transaction(id: "tx-12", type: .expense, amount: 52.40, categoryId: "cat-food", date: daysAgo(9), note: "Dinner with friends", accountId: "acc-main", recurringRuleId: nil, goalId: nil, tags: ["tag-personal"], currency: "USD", exchangeRate: nil, createdAt: daysAgo(9), updatedAt: nil),
        ]

        let income = transactions.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
        let expense = transactions.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
        let savings = income - expense

        dashboard = DashboardInsights(
            balance: 46440.20,
            monthlyIncome: income,
            monthlyExpense: expense,
            monthlySavings: savings,
            savingsRate: income > 0 ? savings / income : 0,
            weekDeltaPct: -0.12,
            spark: (0..<7).map { i in
                DashboardInsights.SparkPoint(date: ISO8601DateFormatter().string(from: daysAgo(6 - i)), total: Double.random(in: 30...200))
            },
            recent: Array(transactions.prefix(5))
        )

        budgets = [
            Budget(id: "bud-1", categoryId: "cat-food", monthlyLimit: 400, rollover: false),
            Budget(id: "bud-2", categoryId: "cat-shopping", monthlyLimit: 300, rollover: false),
            Budget(id: "bud-3", categoryId: "cat-entertainment", monthlyLimit: 100, rollover: false),
        ]

        budgetStatus = [
            BudgetStatusItem(id: "bud-1", categoryId: "cat-food", monthlyLimit: 400, spent: 123.80, remaining: 276.20, ratio: 0.31, status: .ok),
            BudgetStatusItem(id: "bud-2", categoryId: "cat-shopping", monthlyLimit: 300, spent: 340, remaining: -40, ratio: 1.13, status: .over),
            BudgetStatusItem(id: "bud-3", categoryId: "cat-entertainment", monthlyLimit: 100, spent: 15.99, remaining: 84.01, ratio: 0.16, status: .ok),
        ]

        goals = [
            Goal(id: "goal-1", name: "Emergency Fund", targetAmount: 10000, currentAmount: 6500, targetDate: cal.date(byAdding: .month, value: 6, to: now), note: "6 months expenses", archived: false, progress: 0.65),
            Goal(id: "goal-2", name: "Vacation", targetAmount: 3000, currentAmount: 1200, targetDate: cal.date(byAdding: .month, value: 3, to: now), note: "Summer trip", archived: false, progress: 0.40),
        ]

        recurring = [
            RecurringRule(id: "rec-1", name: "Salary", type: .income, amount: 5200, categoryId: "cat-salary", accountId: "acc-main", note: "Monthly salary", cadence: .monthly, anchorDate: daysAgo(30), nextRunAt: cal.date(byAdding: .month, value: 1, to: daysAgo(1))!, lastRunAt: daysAgo(1), active: true),
            RecurringRule(id: "rec-2", name: "Netflix", type: .expense, amount: 15.99, categoryId: "cat-entertainment", accountId: "acc-credit", note: "Streaming", cadence: .monthly, anchorDate: daysAgo(35), nextRunAt: cal.date(byAdding: .month, value: 1, to: daysAgo(5))!, lastRunAt: daysAgo(5), active: true),
            RecurringRule(id: "rec-3", name: "Gym", type: .expense, amount: 65.00, categoryId: "cat-health", accountId: "acc-main", note: "Monthly membership", cadence: .monthly, anchorDate: daysAgo(36), nextRunAt: cal.date(byAdding: .month, value: 1, to: daysAgo(6))!, lastRunAt: daysAgo(6), active: true),
        ]

        monthly = MonthlyInsights(
            month: { let f = DateFormatter(); f.dateFormat = "yyyy-MM"; return f.string(from: now) }(),
            totals: MonthlyInsights.Totals(income: income, expense: expense),
            deltaPct: -0.08,
            cashFlow: (0..<6).map { i in
                let f = DateFormatter(); f.dateFormat = "yyyy-MM"
                let m = cal.date(byAdding: .month, value: -(5 - i), to: now)!
                return MonthlyInsights.CashFlowPoint(month: f.string(from: m), income: Double.random(in: 4000...6500), expense: Double.random(in: 2000...4500))
            },
            allocation: [
                MonthlyInsights.AllocationItem(categoryId: "cat-food", categoryName: "Food & Dining", amount: 123.80, count: 3, share: 0.19),
                MonthlyInsights.AllocationItem(categoryId: "cat-shopping", categoryName: "Shopping", amount: 340, count: 2, share: 0.52),
                MonthlyInsights.AllocationItem(categoryId: "cat-bills", categoryName: "Bills & Utilities", amount: 85, count: 1, share: 0.13),
                MonthlyInsights.AllocationItem(categoryId: "cat-transport", categoryName: "Transport", amount: 35.20, count: 1, share: 0.05),
                MonthlyInsights.AllocationItem(categoryId: "cat-entertainment", categoryName: "Entertainment", amount: 15.99, count: 1, share: 0.02),
                MonthlyInsights.AllocationItem(categoryId: "cat-health", categoryName: "Health", amount: 65, count: 1, share: 0.10),
            ],
            anomalies: [
                MonthlyInsights.Anomaly(categoryId: "cat-shopping", categoryName: "Shopping", amount: 340, average: 200, deltaPct: 0.70),
            ]
        )
    }

    // MARK: - Loading

    func refreshAll() async {
        if isDemo { return }
        await refreshCategories()
        await refreshAccounts()
        await refreshTags()
        async let dash: () = refreshDashboard()
        async let txs: () = refreshTransactions(reset: true)
        async let bud: () = refreshBudgets()
        async let gol: () = refreshGoals()
        _ = await (dash, txs, bud, gol)
    }

    func refreshCategories() async {
        if isDemo { return }
        do {
            let result = try await categoryService.fetchAll()
            self.categories = result.items
            clearError("categories.refresh")
        } catch {
            // Fall back to cache so the UI is not blank when offline.
            if let cached = local?.loadCategories(), !cached.isEmpty {
                self.categories = cached
            }
            record("categories.refresh", error)
        }
    }

    // MARK: - Accounts

    func saveAccount(name: String, type: AccountType, balance: Double, currency: String, icon: String, color: String, existingId: String?) async throws {
        if isDemo {
            if let id = existingId, let i = accounts.firstIndex(where: { $0.id == id }) {
                accounts[i] = Account(id: id, name: name, type: type, balance: balance, currency: currency, isArchived: false, icon: icon, color: color)
            } else {
                accounts.append(Account(id: demoId(), name: name, type: type, balance: balance, currency: currency, isArchived: false, icon: icon, color: color))
            }
            return
        }
        if let id = existingId {
            let _: Account = try await api.patch("/accounts/\(id)", body: [
                "name": AnyEncodable(name),
                "type": AnyEncodable(type.rawValue),
                "balance": AnyEncodable(balance),
                "currency": AnyEncodable(currency),
                "icon": AnyEncodable(icon),
                "color": AnyEncodable(color),
            ])
        } else {
            let _: Account = try await api.post("/accounts", body: [
                "name": AnyEncodable(name),
                "type": AnyEncodable(type.rawValue),
                "balance": AnyEncodable(balance),
                "currency": AnyEncodable(currency),
                "icon": AnyEncodable(icon),
                "color": AnyEncodable(color),
            ])
        }
        await refreshAccounts()
        toast?.success(existingId != nil ? "Account updated" : "Account created")
    }

    func deleteAccount(id: String) async throws {
        if isDemo { accounts.removeAll { $0.id == id }; toast?.success("Account deleted"); return }
        try await api.delete("/accounts/\(id)")
        await refreshAccounts()
        toast?.success("Account deleted")
    }

    // MARK: - Tags

    func saveTag(name: String, color: String, existingId: String?) async throws {
        if isDemo {
            if let id = existingId, let i = tags.firstIndex(where: { $0.id == id }) {
                tags[i] = Tag(id: id, name: name, color: color)
            } else {
                tags.append(Tag(id: demoId(), name: name, color: color))
            }
            return
        }
        if let id = existingId {
            let _: Tag = try await api.patch("/tags/\(id)", body: [
                "name": AnyEncodable(name),
                "color": AnyEncodable(color),
            ])
        } else {
            let _: Tag = try await api.post("/tags", body: [
                "name": AnyEncodable(name),
                "color": AnyEncodable(color),
            ])
        }
        await refreshTags()
        toast?.success(existingId != nil ? "Tag updated" : "Tag created")
    }

    func deleteTag(id: String) async throws {
        if isDemo { tags.removeAll { $0.id == id }; toast?.success("Tag deleted"); return }
        try await api.delete("/tags/\(id)")
        await refreshTags()
        toast?.success("Tag deleted")
    }

    func refreshAccounts() async {
        if isDemo { return }
        do {
            let res: ListResponse<Account> = try await api.get("/accounts")
            self.accounts = res.items
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func refreshTags() async {
        if isDemo { return }
        do {
            let res: ListResponse<Tag> = try await api.get("/tags")
            self.tags = res.items
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func refreshDashboard() async {
        if isDemo { rebuildDemoDashboard(); return }
        do {
            self.dashboard = try await api.get("/insights/dashboard")
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func refreshMonthly(month: String) async {
        if isDemo { return }
        do {
            self.monthly = try await api.get(
                "/insights/monthly",
                query: [URLQueryItem(name: "month", value: month)]
            )
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func refreshTransactions(reset: Bool = false, filter: TransactionFilter = .init()) async {
        if isDemo { return }
        if reset { transactions = []; nextCursor = nil }
        do {
            let result = try await transactionService.fetchAll(reset: reset, filter: filter)
            transactions = result.items
            nextCursor = result.nextCursor
            clearError("transactions.refresh")
        } catch {
            if reset, let cached = local?.loadTransactions(), !cached.isEmpty {
                self.transactions = cached
            }
            record("transactions.refresh", error)
        }
    }

    func createTransaction(_ input: CreateTransactionBody) async throws -> Transaction {
        if isDemo {
            let t = Transaction(id: demoId(), type: TransactionType(rawValue: input.type) ?? .expense, amount: input.amount, categoryId: input.categoryId, date: input.date, note: input.note ?? "", accountId: input.accountId ?? "acc-main", recurringRuleId: nil, goalId: nil, tags: input.tags ?? [], currency: input.currency ?? "USD", exchangeRate: input.exchangeRate, createdAt: Date(), updatedAt: nil)
            transactions.insert(t, at: 0)
            rebuildDemoDashboard()
            toast?.success("Transaction added")
            return t
        }
        let t: Transaction = try await transactionService.create(from: input)
        transactions.insert(t, at: 0)
        await refreshDashboard()
        toast?.success("Transaction added")
        return t
    }

    func updateTransaction(id: String, body: CreateTransactionBody) async throws -> Transaction {
        if isDemo {
            let t = Transaction(id: id, type: TransactionType(rawValue: body.type) ?? .expense, amount: body.amount, categoryId: body.categoryId, date: body.date, note: body.note ?? "", accountId: body.accountId ?? "acc-main", recurringRuleId: nil, goalId: nil, tags: body.tags ?? [], currency: body.currency ?? "USD", exchangeRate: body.exchangeRate, createdAt: Date(), updatedAt: Date())
            if let i = transactions.firstIndex(where: { $0.id == id }) { transactions[i] = t }
            rebuildDemoDashboard()
            return t
        }
        let t: Transaction = try await transactionService.update(id: id, body: body)
        if let i = transactions.firstIndex(where: { $0.id == id }) { transactions[i] = t }
        await refreshDashboard()
        toast?.success("Transaction updated")
        return t
    }

    func deleteTransaction(id: String) async throws {
        if isDemo { transactions.removeAll { $0.id == id }; rebuildDemoDashboard(); toast?.success("Transaction deleted"); return }
        try await transactionService.delete(id: id)
        transactions.removeAll { $0.id == id }
        await refreshDashboard()
        toast?.success("Transaction deleted")
    }

    // MARK: - Budgets (delegated to BudgetService)

    func refreshBudgets() async {
        if isDemo { return }
        do {
            let result = try await budgetService.fetchAll()
            self.budgets = result.budgets
            self.budgetStatus = result.status
            clearError("budgets.refresh")
        } catch {
            if let cached = local?.loadBudgets(), !cached.isEmpty {
                self.budgets = cached
            }
            record("budgets.refresh", error)
        }
    }

    func saveBudget(categoryId: String, monthlyLimit: Double, existingId: String?) async throws {
        if isDemo {
            if let id = existingId, let i = budgets.firstIndex(where: { $0.id == id }) {
                budgets[i] = Budget(id: id, categoryId: categoryId, monthlyLimit: monthlyLimit, rollover: false)
            } else {
                budgets.append(Budget(id: demoId(), categoryId: categoryId, monthlyLimit: monthlyLimit, rollover: false))
            }
            return
        }
        try await budgetService.save(categoryId: categoryId, monthlyLimit: monthlyLimit, existingId: existingId)
        await refreshBudgets()
        toast?.success(existingId != nil ? "Budget updated" : "Budget created")
    }


    func deleteBudget(id: String) async throws {
        if isDemo { budgets.removeAll { $0.id == id }; budgetStatus.removeAll { $0.id == id }; toast?.success("Budget deleted"); return }
        try await budgetService.delete(id: id)
        await refreshBudgets()
        toast?.success("Budget deleted")
    }

    // MARK: - Goals

    func refreshGoals() async {
        if isDemo { return }
        do {
            let res: ListResponse<Goal> = try await api.get("/goals")
            self.goals = res.items
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func saveGoal(name: String, target: Double, targetDate: Date?, note: String, existingId: String?) async throws {
        if isDemo {
            if let id = existingId, let i = goals.firstIndex(where: { $0.id == id }) {
                goals[i] = Goal(id: id, name: name, targetAmount: target, currentAmount: goals[i].currentAmount, targetDate: targetDate, note: note, archived: false, progress: goals[i].currentAmount / max(target, 1))
            } else {
                goals.append(Goal(id: demoId(), name: name, targetAmount: target, currentAmount: 0, targetDate: targetDate, note: note, archived: false, progress: 0))
            }
            return
        }
        if let id = existingId {
            let _: Goal = try await api.patch("/goals/\(id)", body: [
                "name": AnyEncodable(name),
                "targetAmount": AnyEncodable(target),
                "targetDate": AnyEncodable(targetDate),
                "note": AnyEncodable(note),
            ])
        } else {
            let _: Goal = try await api.post("/goals", body: [
                "name": AnyEncodable(name),
                "targetAmount": AnyEncodable(target),
                "targetDate": AnyEncodable(targetDate),
                "note": AnyEncodable(note),
            ])
        }
        await refreshGoals()
        toast?.success(existingId != nil ? "Goal updated" : "Goal created")
    }

    func contribute(goalId: String, amount: Double) async throws {
        if isDemo {
            if let i = goals.firstIndex(where: { $0.id == goalId }) {
                let g = goals[i]
                let newCurrent = g.currentAmount + amount
                goals[i] = Goal(id: g.id, name: g.name, targetAmount: g.targetAmount, currentAmount: newCurrent, targetDate: g.targetDate, note: g.note, archived: g.archived, progress: newCurrent / max(g.targetAmount, 1))
            }
            return
        }
        let _: Goal = try await api.post("/goals/\(goalId)/contribute", body: ["amount": amount])
        await refreshGoals()
    }

    func deleteGoal(id: String) async throws {
        if isDemo { goals.removeAll { $0.id == id }; toast?.success("Goal deleted"); return }
        try await api.delete("/goals/\(id)")
        await refreshGoals()
        toast?.success("Goal deleted")
    }

    // MARK: - Recurring

    func refreshRecurring() async {
        if isDemo { return }
        do {
            let res: ListResponse<RecurringRule> = try await api.get("/recurring")
            self.recurring = res.items
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func saveRecurring(_ body: RecurringCreateBody, existingId: String?) async throws {
        if isDemo {
            let cadence = RecurringRule.Cadence(rawValue: body.cadence) ?? .monthly
            let txType = TransactionType(rawValue: body.type) ?? .expense
            if let id = existingId, let i = recurring.firstIndex(where: { $0.id == id }) {
                recurring[i] = RecurringRule(id: id, name: body.name, type: txType, amount: body.amount, categoryId: body.categoryId, accountId: body.accountId ?? "acc-main", note: body.note ?? "", cadence: cadence, anchorDate: body.anchorDate, nextRunAt: body.anchorDate, lastRunAt: nil, active: body.active ?? true)
            } else {
                recurring.append(RecurringRule(id: demoId(), name: body.name, type: txType, amount: body.amount, categoryId: body.categoryId, accountId: body.accountId ?? "acc-main", note: body.note ?? "", cadence: cadence, anchorDate: body.anchorDate, nextRunAt: body.anchorDate, lastRunAt: nil, active: true))
            }
            return
        }
        if let id = existingId {
            let _: RecurringRule = try await api.patch("/recurring/\(id)", body: body)
        } else {
            let _: RecurringRule = try await api.post("/recurring", body: body)
        }
        await refreshRecurring()
        toast?.success(existingId != nil ? "Rule updated" : "Rule created")
    }

    func deleteRecurring(id: String) async throws {
        if isDemo { recurring.removeAll { $0.id == id }; toast?.success("Rule deleted"); return }
        try await api.delete("/recurring/\(id)")
        await refreshRecurring()
        toast?.success("Rule deleted")
    }

    // MARK: - Category (delegated to CategoryService)

    /// Creates a category and returns the new record so callers can auto-select it.
    @discardableResult
    func createCategory(name: String, kind: TransactionType, icon: String) async throws -> Category {
        if isDemo {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let new = Category(id: demoId(), name: trimmed, kind: kind, icon: icon, isSystem: false, archived: false)
            categories.append(new)
            clearError("category.create")
            return new
        }
        do {
            let created = try await categoryService.create(name: name, kind: kind, icon: icon)
            await refreshCategories()
            clearError("category.create")
            return categories.first(where: { $0.id == created.id }) ?? created
        } catch {
            record("category.create", error)
            throw error
        }
    }

    func updateCategory(id: String, name: String, icon: String) async throws {
        guard let existing = categories.first(where: { $0.id == id }) else { return }
        if existing.isSystem { throw CategoryService.Failure.systemImmutable }

        if isDemo {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if let i = categories.firstIndex(where: { $0.id == id }) {
                categories[i] = Category(
                    id: id, name: trimmed, kind: existing.kind,
                    icon: icon, isSystem: existing.isSystem, archived: existing.archived
                )
            }
            clearError("category.update")
            return
        }

        do {
            let validated = try categoryService.validateName(name, kind: existing.kind, in: categories, excludingId: id)
            let _: Category = try await categoryService.update(id: id, name: validated, icon: icon)
            await refreshCategories()
            clearError("category.update")
        } catch {
            record("category.update", error)
            throw error
        }
    }

    func deleteCategory(id: String) async throws {
        guard let existing = categories.first(where: { $0.id == id }) else { return }
        if existing.isSystem { throw CategoryService.Failure.systemImmutable }

        if isDemo {
            categories.removeAll { $0.id == id }
            clearError("category.delete")
            return
        }

        do {
            try await categoryService.delete(id: id)
            await refreshCategories()
            clearError("category.delete")
        } catch {
            record("category.delete", error)
            throw error
        }
    }

    func archiveCategory(id: String, archived: Bool) async throws {
        guard let existing = categories.first(where: { $0.id == id }) else { return }
        if isDemo {
            if let i = categories.firstIndex(where: { $0.id == id }) {
                categories[i] = Category(
                    id: existing.id, name: existing.name, kind: existing.kind,
                    icon: existing.icon, isSystem: existing.isSystem, archived: archived
                )
            }
            return
        }

        do {
            let _: Category = try await categoryService.setArchived(id: id, archived: archived)
            await refreshCategories()
        } catch {
            record("category.archive", error)
            throw error
        }
    }

    // MARK: - Export

    func exportCSV(from: Date?, to: Date?) async throws -> Data {
        if isDemo {
            var csv = "Date,Type,Amount,Category,Note,Account\n"
            let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
            for t in transactions {
                let catName = categoryById[t.categoryId]?.name ?? t.categoryId
                let accName = accountById[t.accountId]?.name ?? t.accountId
                csv += "\(df.string(from: t.date)),\(t.type.rawValue),\(t.amount),\(catName),\(t.note),\(accName)\n"
            }
            return csv.data(using: .utf8) ?? Data()
        }
        return try await transactionService.exportCSV(from: from, to: to)
    }

    // MARK: - Demo helpers

    private func rebuildDemoDashboard() {
        let income = transactions.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
        let expense = transactions.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
        let savings = income - expense
        let cal = Calendar.current
        let now = Date()
        func daysAgo(_ d: Int) -> Date { cal.date(byAdding: .day, value: -d, to: now)! }

        dashboard = DashboardInsights(
            balance: accounts.reduce(0) { $0 + $1.balance },
            monthlyIncome: income,
            monthlyExpense: expense,
            monthlySavings: savings,
            savingsRate: income > 0 ? savings / income : 0,
            weekDeltaPct: dashboard?.weekDeltaPct ?? -0.12,
            spark: (0..<7).map { i in
                DashboardInsights.SparkPoint(date: ISO8601DateFormatter().string(from: daysAgo(6 - i)), total: Double.random(in: 30...200))
            },
            recent: Array(transactions.prefix(5))
        )
    }
}

struct TransactionFilter: Equatable {
    var from: Date?
    var to: Date?
    var categoryId: String?
    var accountId: String?
    var type: TransactionType?
    var tagIds: [String] = []
    var search: String = ""

    func queryItems(cursor: String?) -> [URLQueryItem] {
        let iso = ISO8601DateFormatter()
        var q: [URLQueryItem] = []
        if let from { q.append(URLQueryItem(name: "from", value: iso.string(from: from))) }
        if let to { q.append(URLQueryItem(name: "to", value: iso.string(from: to))) }
        if let categoryId { q.append(URLQueryItem(name: "categoryId", value: categoryId)) }
        if let accountId { q.append(URLQueryItem(name: "accountId", value: accountId)) }
        if let type { q.append(URLQueryItem(name: "type", value: type.rawValue)) }
        if !tagIds.isEmpty { q.append(URLQueryItem(name: "tags", value: tagIds.joined(separator: ","))) }
        let trimmed = search.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { q.append(URLQueryItem(name: "q", value: trimmed)) }
        if let cursor { q.append(URLQueryItem(name: "cursor", value: cursor)) }
        return q
    }
}

struct CreateTransactionBody: Encodable {
    let type: String
    let amount: Double
    let categoryId: String
    let date: Date
    let note: String?
    let accountId: String?
    let tags: [String]?
    let currency: String?
    let exchangeRate: Double?
}

struct RecurringCreateBody: Encodable {
    let name: String
    let type: String
    let amount: Double
    let categoryId: String
    let accountId: String?
    let note: String?
    let cadence: String
    let anchorDate: Date
    var active: Bool? = nil
}

/// Type-erased Encodable wrapper so we can mix values in dictionary bodies.
struct AnyEncodable: Encodable {
    private let encodeFn: (Encoder) throws -> Void
    init<T: Encodable>(_ value: T) {
        self.encodeFn = value.encode
    }
    init(_ value: Date?) {
        self.encodeFn = { enc in
            var c = enc.singleValueContainer()
            if let d = value { try c.encode(d) } else { try c.encodeNil() }
        }
    }
    func encode(to encoder: Encoder) throws { try encodeFn(encoder) }
}
