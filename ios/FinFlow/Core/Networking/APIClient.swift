import Foundation

struct EmptyBody: Codable {}

actor APIClient {
    private let baseURL: URL
    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder
    private var token: String?

    init(baseURL: URL, session: URLSession? = nil) {
        self.baseURL = baseURL
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForResource = 15
            config.timeoutIntervalForRequest = 10
            config.waitsForConnectivity = false
            self.session = URLSession(configuration: config)
        }
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        self.decoder = d
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        self.encoder = e
        self.token = KeychainStore.loadToken()
    }

    func setToken(_ t: String?) {
        self.token = t
        if let t { KeychainStore.saveToken(t) } else { KeychainStore.deleteToken() }
    }

    func get<T: Decodable>(_ path: String, query: [URLQueryItem] = []) async throws -> T {
        try await send(path: path, method: "GET", query: query, body: EmptyBody?.none)
    }

    func delete(_ path: String) async throws {
        let _: EmptyBody = try await send(path: path, method: "DELETE", body: EmptyBody?.none, expectNoContent: true)
    }

    func post<In: Encodable, Out: Decodable>(_ path: String, body: In) async throws -> Out {
        try await send(path: path, method: "POST", body: body)
    }

    func patch<In: Encodable, Out: Decodable>(_ path: String, body: In) async throws -> Out {
        try await send(path: path, method: "PATCH", body: body)
    }

    /// Download raw bytes (used for CSV export).
    func getData(_ path: String, query: [URLQueryItem] = []) async throws -> Data {
        let url = try buildURL(path: path, query: query)
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        if let token { req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let (data, resp): (Data, URLResponse)
        do {
            (data, resp) = try await session.data(for: req)
        } catch {
            throw APIError.transport(error)
        }
        try validate(data: data, response: resp)
        return data
    }

    // MARK: - Private

    private func buildURL(path: String, query: [URLQueryItem]) throws -> URL {
        guard var comps = URLComponents(
            url: baseURL.appendingPathComponent(path),
            resolvingAgainstBaseURL: false
        ) else {
            throw APIError.invalidURL
        }
        if !query.isEmpty { comps.queryItems = query }
        guard let url = comps.url else { throw APIError.invalidURL }
        return url
    }

    private func send<In: Encodable, Out: Decodable>(
        path: String,
        method: String,
        query: [URLQueryItem] = [],
        body: In?,
        expectNoContent: Bool = false
    ) async throws -> Out {
        let url = try buildURL(path: path, query: query)
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token { req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }

        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try encoder.encode(body)
        }

        let (data, resp): (Data, URLResponse)
        do {
            (data, resp) = try await session.data(for: req)
        } catch {
            throw APIError.transport(error)
        }

        try validate(data: data, response: resp)

        if expectNoContent || data.isEmpty {
            guard let empty = EmptyBody() as? Out else {
                throw APIError.invalidResponse
            }
            return empty
        }

        do {
            return try decoder.decode(Out.self, from: data)
        } catch {
            throw APIError.decoding(error)
        }
    }

    private func validate(data: Data, response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        if (200..<300).contains(http.statusCode) { return }
        if http.statusCode == 401 { throw APIError.unauthenticated }
        if let decoded = try? decoder.decode(APIErrorBody.self, from: data) {
            throw APIError.server(status: http.statusCode, code: decoded.error.code, message: decoded.error.message)
        }
        throw APIError.server(
            status: http.statusCode,
            code: "unknown",
            message: "Request failed with status \(http.statusCode)."
        )
    }
}
