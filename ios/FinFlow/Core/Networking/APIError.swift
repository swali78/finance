import Foundation

struct APIErrorBody: Decodable {
    struct Payload: Decodable {
        let code: String
        let message: String
    }
    let error: Payload
}

enum APIError: LocalizedError {
    case transport(Error)
    case decoding(Error)
    case server(status: Int, code: String, message: String)
    case unauthenticated
    case invalidResponse
    case invalidURL

    var errorDescription: String? {
        switch self {
        case .transport(let e): return e.localizedDescription
        case .decoding: return "Could not decode server response."
        case .server(_, _, let message): return message
        case .unauthenticated: return "Session expired. Please sign in again."
        case .invalidResponse: return "Invalid server response."
        case .invalidURL: return "Could not construct a valid request URL."
        }
    }
}
