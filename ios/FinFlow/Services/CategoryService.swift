import Foundation

/// Owns categories: fetch, create, update, delete, archive — plus cache I/O and
/// validation. Returns plain values; the orchestrator (DataStore) maps results
/// into observable state, freshness metadata, scoped errors, and toasts.
@MainActor
final class CategoryService {
    private let api: APIClient
    private let local: LocalStore?

    /// Callback invoked when an operation succeeds. Scope identifies the operation (e.g., "categories.refresh").
    var onSuccess: ((String) -> Void)?
    /// Callback invoked when an operation fails. Scope identifies the operation and error provides details.
    var onError: ((String, Error) -> Void)?

    init(api: APIClient, local: LocalStore?) {
        self.api = api
        self.local = local
    }

    enum Failure: LocalizedError {
        case duplicateName
        case emptyName
        case systemImmutable

        var errorDescription: String? {
            switch self {
            case .duplicateName: return "A category with that name already exists."
            case .emptyName: return "Category name cannot be empty."
            case .systemImmutable: return "System categories cannot be modified or deleted."
            }
        }
    }

    struct FetchResult {
        let items: [Category]
        let isFromCache: Bool
    }

    func loadCached() -> [Category] {
        local?.loadCategories() ?? []
    }

    func fetchAll() async throws -> FetchResult {
        do {
            let res: ListResponse<Category> = try await api.get("/categories")
            local?.saveCategories(res.items)
            return FetchResult(items: res.items, isFromCache: false)
        } catch {
            let cached = local?.loadCategories() ?? []
            if !cached.isEmpty {
                return FetchResult(items: cached, isFromCache: true)
            }
            throw error
        }
    }

    func validateName(_ name: String, kind: TransactionType, in existing: [Category], excludingId: String? = nil) throws -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw Failure.emptyName }
        let collision = existing.contains { c in
            c.id != excludingId
                && c.kind == kind
                && c.name.caseInsensitiveCompare(trimmed) == .orderedSame
        }
        if collision { throw Failure.duplicateName }
        return trimmed
    }

    func create(name: String, kind: TransactionType, icon: String) async throws -> Category {
        let res: Category = try await api.post("/categories", body: [
            "name": AnyEncodable(name),
            "kind": AnyEncodable(kind.rawValue),
            "icon": AnyEncodable(icon),
        ])
        return res
    }

    func update(id: String, name: String, icon: String) async throws -> Category {
        try await api.patch("/categories/\(id)", body: [
            "name": AnyEncodable(name),
            "icon": AnyEncodable(icon),
        ])
    }

    func delete(id: String) async throws {
        try await api.delete("/categories/\(id)")
    }

    func setArchived(id: String, archived: Bool) async throws -> Category {
        try await api.patch("/categories/\(id)", body: [
            "archived": AnyEncodable(archived),
        ])
    }
}
