import Foundation
import SwiftUI

@MainActor
@Observable
final class DataStore {
    var categories: [Category] = []
    var transactions: [Transaction] = []
    var nextCursor: String?
    var dashboard: DashboardInsights?
    var monthly: MonthlyInsights?
    var budgets: [Budget] = []
    var budgetStatus: [BudgetStatusItem] = []
    var goals: [Goal] = []
    var recurring: [RecurringRule] = []

    var isLoading = false
    var lastError: String?

    private let api: APIClient

    init(api: APIClient) {
        self.api = api
    }

    func reset() {
        categories = []
        transactions = []
        dashboard = nil
        monthly = nil
        budgets = []
        budgetStatus = []
        goals = []
        recurring = []
        nextCursor = nil
    }

    var categoryById: [String: Category] {
        Dictionary(uniqueKeysWithValues: categories.map { ($0.id, $0) })
    }

    // MARK: - Loading

    func refreshAll() async {
        await refreshCategories()
        async let dash: () = refreshDashboard()
        async let txs: () = refreshTransactions(reset: true)
        async let bud: () = refreshBudgets()
        async let gol: () = refreshGoals()
        _ = await (dash, txs, bud, gol)
    }

    func refreshCategories() async {
        do {
            let res: ListResponse<Category> = try await api.get("/categories")
            self.categories = res.items
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func refreshDashboard() async {
        do {
            self.dashboard = try await api.get("/insights/dashboard")
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func refreshMonthly(month: String) async {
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
        if reset { transactions = []; nextCursor = nil }
        do {
            let res: PagedResponse<Transaction> = try await api.get(
                "/transactions",
                query: filter.queryItems(cursor: nextCursor)
            )
            transactions.append(contentsOf: res.items)
            nextCursor = res.nextCursor
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func createTransaction(_ input: CreateTransactionBody) async throws -> Transaction {
        let t: Transaction = try await api.post("/transactions", body: input)
        transactions.insert(t, at: 0)
        await refreshDashboard()
        return t
    }

    func updateTransaction(id: String, body: CreateTransactionBody) async throws -> Transaction {
        let t: Transaction = try await api.patch("/transactions/\(id)", body: body)
        if let i = transactions.firstIndex(where: { $0.id == id }) { transactions[i] = t }
        await refreshDashboard()
        return t
    }

    func deleteTransaction(id: String) async throws {
        try await api.delete("/transactions/\(id)")
        transactions.removeAll { $0.id == id }
        await refreshDashboard()
    }

    // MARK: - Budgets

    func refreshBudgets() async {
        do {
            async let l: ListResponse<Budget> = api.get("/budgets")
            async let s: BudgetStatusResponse = api.get("/budgets/status")
            self.budgets = try await l.items
            self.budgetStatus = try await s.items
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func saveBudget(categoryId: String, monthlyLimit: Double, existingId: String?) async throws {
        if let id = existingId {
            let _: Budget = try await api.patch("/budgets/\(id)", body: ["monthlyLimit": monthlyLimit])
        } else {
            let _: Budget = try await api.post("/budgets", body: ["categoryId": categoryId, "monthlyLimit": monthlyLimit] as [String: AnyEncodable])
        }
        await refreshBudgets()
    }

    func deleteBudget(id: String) async throws {
        try await api.delete("/budgets/\(id)")
        await refreshBudgets()
    }

    // MARK: - Goals

    func refreshGoals() async {
        do {
            let res: ListResponse<Goal> = try await api.get("/goals")
            self.goals = res.items
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func saveGoal(name: String, target: Double, targetDate: Date?, note: String, existingId: String?) async throws {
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
    }

    func contribute(goalId: String, amount: Double) async throws {
        let _: Goal = try await api.post("/goals/\(goalId)/contribute", body: ["amount": amount])
        await refreshGoals()
    }

    func deleteGoal(id: String) async throws {
        try await api.delete("/goals/\(id)")
        await refreshGoals()
    }

    // MARK: - Recurring

    func refreshRecurring() async {
        do {
            let res: ListResponse<RecurringRule> = try await api.get("/recurring")
            self.recurring = res.items
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription
        }
    }

    func saveRecurring(_ body: RecurringCreateBody, existingId: String?) async throws {
        if let id = existingId {
            let _: RecurringRule = try await api.patch("/recurring/\(id)", body: body)
        } else {
            let _: RecurringRule = try await api.post("/recurring", body: body)
        }
        await refreshRecurring()
    }

    func deleteRecurring(id: String) async throws {
        try await api.delete("/recurring/\(id)")
        await refreshRecurring()
    }

    // MARK: - Category

    func createCategory(name: String, kind: TransactionType, icon: String) async throws {
        let _: Category = try await api.post("/categories", body: [
            "name": AnyEncodable(name),
            "kind": AnyEncodable(kind.rawValue),
            "icon": AnyEncodable(icon),
        ])
        await refreshCategories()
    }

    // MARK: - Export

    func exportCSV(from: Date?, to: Date?) async throws -> Data {
        var items: [URLQueryItem] = []
        let iso = ISO8601DateFormatter()
        if let from { items.append(URLQueryItem(name: "from", value: iso.string(from: from))) }
        if let to { items.append(URLQueryItem(name: "to", value: iso.string(from: to))) }
        return try await api.getData("/export/transactions.csv", query: items)
    }
}

struct TransactionFilter: Equatable {
    var from: Date?
    var to: Date?
    var categoryId: String?
    var type: TransactionType?
    var search: String = ""

    func queryItems(cursor: String?) -> [URLQueryItem] {
        let iso = ISO8601DateFormatter()
        var q: [URLQueryItem] = []
        if let from { q.append(URLQueryItem(name: "from", value: iso.string(from: from))) }
        if let to { q.append(URLQueryItem(name: "to", value: iso.string(from: to))) }
        if let categoryId { q.append(URLQueryItem(name: "categoryId", value: categoryId)) }
        if let type { q.append(URLQueryItem(name: "type", value: type.rawValue)) }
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
    let account: String?
}

struct RecurringCreateBody: Encodable {
    let name: String
    let type: String
    let amount: Double
    let categoryId: String
    let account: String?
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
