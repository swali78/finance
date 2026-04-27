import Foundation

/// Owns transactions: CRUD, filtering, pagination, export — plus cache I/O and
/// orchestration with dashboard refresh. Service is stateless; orchestrator (DataStore)
/// holds the observable state.
@MainActor
final class TransactionService {
    private let api: APIClient
    private let local: LocalStore?

    init(api: APIClient, local: LocalStore?) {
        self.api = api
        self.local = local
    }

    struct FetchResult {
        let items: [Transaction]
        let nextCursor: String?
        let isFromCache: Bool
    }

    func loadCached() -> [Transaction] {
        local?.loadTransactions() ?? []
    }

    func fetchAll(reset: Bool = false, filter: TransactionFilter = .init()) async throws -> FetchResult {
        do {
            let res: PagedResponse<Transaction> = try await api.get(
                "/transactions",
                query: filter.queryItems(cursor: reset ? nil : nil)
            )
            let items = reset ? res.items : res.items
            local?.saveTransactions(items)
            return FetchResult(items: items, nextCursor: res.nextCursor, isFromCache: false)
        } catch {
            let cached = local?.loadTransactions() ?? []
            if !cached.isEmpty {
                return FetchResult(items: cached, nextCursor: nil, isFromCache: true)
            }
            throw error
        }
    }

    func create(from input: CreateTransactionBody) async throws -> Transaction {
        try await api.post("/transactions", body: input)
    }

    func update(id: String, body: CreateTransactionBody) async throws -> Transaction {
        try await api.patch("/transactions/\(id)", body: body)
    }

    func delete(id: String) async throws {
        try await api.delete("/transactions/\(id)")
    }

    func exportCSV(from: Date?, to: Date?) async throws -> Data {
        var items: [URLQueryItem] = []
        let iso = ISO8601DateFormatter()
        if let from { items.append(URLQueryItem(name: "from", value: iso.string(from: from))) }
        if let to { items.append(URLQueryItem(name: "to", value: iso.string(from: to))) }
        return try await api.getData("/export/transactions.csv", query: items)
    }
}
