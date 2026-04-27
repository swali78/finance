import Foundation
import SwiftUI

/// Owns budgets: CRUD and status retrieval — plus cache I/O. Service is stateless;
/// orchestrator (DataStore) holds the observable state.
@MainActor
final class BudgetService {
    private let api: APIClient
    private let local: LocalStore?

    init(api: APIClient, local: LocalStore?) {
        self.api = api
        self.local = local
    }

    struct FetchResult {
        let budgets: [Budget]
        let status: [BudgetStatusItem]
        let isFromCache: Bool
    }

    func loadCached() -> [Budget] {
        local?.loadBudgets() ?? []
    }

    func fetchAll() async throws -> FetchResult {
        do {
            async let budgetsReq: ListResponse<Budget> = api.get("/budgets")
            async let statusReq: BudgetStatusResponse = api.get("/budgets/status")
            let budgets = try await budgetsReq.items
            let status = try await statusReq.items
            local?.saveBudgets(budgets)
            return FetchResult(budgets: budgets, status: status, isFromCache: false)
        } catch {
            let cached = local?.loadBudgets() ?? []
            if !cached.isEmpty {
                return FetchResult(budgets: cached, status: [], isFromCache: true)
            }
            throw error
        }
    }

    func save(categoryId: String, monthlyLimit: Double, existingId: String?) async throws {
        if let id = existingId {
            let _: Budget = try await api.patch("/budgets/\(id)", body: ["monthlyLimit": AnyEncodable(monthlyLimit)])
        } else {
            let _: Budget = try await api.post("/budgets", body: ["categoryId": AnyEncodable(categoryId), "monthlyLimit": AnyEncodable(monthlyLimit)])
        }
    }

    func delete(id: String) async throws {
        try await api.delete("/budgets/\(id)")
    }
}
