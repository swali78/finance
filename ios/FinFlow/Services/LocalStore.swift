import Foundation
import SwiftData

// MARK: - SwiftData persistent models
//
// API DTOs (Transaction / Category / Budget) are kept as Codable structs because
// the app already serializes them across the network. Persistent twins below mirror
// the fields we need to render the app while offline. We never sync conflicts —
// the API is the source of truth and these rows are wiped + replaced on each
// successful fetch.

@Model
final class CachedCategory {
    @Attribute(.unique) var id: String
    var name: String
    var kindRaw: String
    var icon: String
    var isSystem: Bool
    var archived: Bool

    init(id: String, name: String, kindRaw: String, icon: String, isSystem: Bool, archived: Bool) {
        self.id = id
        self.name = name
        self.kindRaw = kindRaw
        self.icon = icon
        self.isSystem = isSystem
        self.archived = archived
    }

    func toDomain() -> Category? {
        guard let kind = TransactionType(rawValue: kindRaw) else { return nil }
        return Category(id: id, name: name, kind: kind, icon: icon, isSystem: isSystem, archived: archived)
    }
}

@Model
final class CachedTransaction {
    @Attribute(.unique) var id: String
    var typeRaw: String
    var amount: Double
    var categoryId: String
    var date: Date
    var note: String
    var accountId: String
    var tagsCSV: String
    var currency: String
    var exchangeRate: Double?
    var createdAt: Date?
    var updatedAt: Date?

    init(
        id: String, typeRaw: String, amount: Double, categoryId: String, date: Date,
        note: String, accountId: String, tagsCSV: String, currency: String,
        exchangeRate: Double?, createdAt: Date?, updatedAt: Date?
    ) {
        self.id = id
        self.typeRaw = typeRaw
        self.amount = amount
        self.categoryId = categoryId
        self.date = date
        self.note = note
        self.accountId = accountId
        self.tagsCSV = tagsCSV
        self.currency = currency
        self.exchangeRate = exchangeRate
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    func toDomain() -> Transaction? {
        guard let type = TransactionType(rawValue: typeRaw) else { return nil }
        let tags = tagsCSV.isEmpty ? [] : tagsCSV.components(separatedBy: ",")
        return Transaction(
            id: id, type: type, amount: amount, categoryId: categoryId,
            date: date, note: note, accountId: accountId,
            recurringRuleId: nil, goalId: nil, tags: tags,
            currency: currency, exchangeRate: exchangeRate,
            createdAt: createdAt, updatedAt: updatedAt
        )
    }
}

@Model
final class CachedBudget {
    @Attribute(.unique) var id: String
    var categoryId: String
    var monthlyLimit: Double
    var rollover: Bool

    init(id: String, categoryId: String, monthlyLimit: Double, rollover: Bool) {
        self.id = id
        self.categoryId = categoryId
        self.monthlyLimit = monthlyLimit
        self.rollover = rollover
    }

    func toDomain() -> Budget {
        Budget(id: id, categoryId: categoryId, monthlyLimit: monthlyLimit, rollover: rollover)
    }
}

// MARK: - LocalStore
//
// Thin facade over a SwiftData `ModelContainer`. DataStore writes to it after every
// successful API fetch, and reads from it when an API fetch fails. The container is
// optional — if SwiftData fails to bootstrap (e.g. corrupted store) we degrade
// silently to API-only mode rather than crashing.

@MainActor
final class LocalStore {
    private let container: ModelContainer?

    init() {
        do {
            self.container = try ModelContainer(for: CachedCategory.self, CachedTransaction.self, CachedBudget.self)
        } catch {
            // Best-effort: app continues without offline cache.
            self.container = nil
        }
    }

    private var context: ModelContext? { container?.mainContext }

    // MARK: Categories

    func saveCategories(_ items: [Category]) {
        guard let ctx = context else { return }
        do {
            try ctx.delete(model: CachedCategory.self)
            for c in items {
                ctx.insert(CachedCategory(
                    id: c.id, name: c.name, kindRaw: c.kind.rawValue,
                    icon: c.icon, isSystem: c.isSystem, archived: c.archived
                ))
            }
            try ctx.save()
        } catch {
            // Cache write failures are non-fatal.
        }
    }

    func loadCategories() -> [Category] {
        guard let ctx = context else { return [] }
        let rows = (try? ctx.fetch(FetchDescriptor<CachedCategory>())) ?? []
        return rows.compactMap { $0.toDomain() }
    }

    // MARK: Transactions

    func saveTransactions(_ items: [Transaction]) {
        guard let ctx = context else { return }
        do {
            try ctx.delete(model: CachedTransaction.self)
            for t in items {
                ctx.insert(CachedTransaction(
                    id: t.id,
                    typeRaw: t.type.rawValue,
                    amount: t.amount,
                    categoryId: t.categoryId,
                    date: t.date,
                    note: t.note,
                    accountId: t.accountId,
                    tagsCSV: t.tags.joined(separator: ","),
                    currency: t.currency,
                    exchangeRate: t.exchangeRate,
                    createdAt: t.createdAt,
                    updatedAt: t.updatedAt
                ))
            }
            try ctx.save()
        } catch {
            // ignore
        }
    }

    func loadTransactions() -> [Transaction] {
        guard let ctx = context else { return [] }
        var d = FetchDescriptor<CachedTransaction>()
        d.sortBy = [SortDescriptor(\.date, order: .reverse)]
        let rows = (try? ctx.fetch(d)) ?? []
        return rows.compactMap { $0.toDomain() }
    }

    // MARK: Budgets

    func saveBudgets(_ items: [Budget]) {
        guard let ctx = context else { return }
        do {
            try ctx.delete(model: CachedBudget.self)
            for b in items {
                ctx.insert(CachedBudget(
                    id: b.id, categoryId: b.categoryId,
                    monthlyLimit: b.monthlyLimit, rollover: b.rollover
                ))
            }
            try ctx.save()
        } catch {
            // ignore
        }
    }

    func loadBudgets() -> [Budget] {
        guard let ctx = context else { return [] }
        let rows = (try? ctx.fetch(FetchDescriptor<CachedBudget>())) ?? []
        return rows.map { $0.toDomain() }
    }

    func clearAll() {
        guard let ctx = context else { return }
        try? ctx.delete(model: CachedCategory.self)
        try? ctx.delete(model: CachedTransaction.self)
        try? ctx.delete(model: CachedBudget.self)
        try? ctx.save()
    }
}
