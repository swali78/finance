import Foundation

enum AppEnv {
    case dev
    case staging
    case prod

    var baseURL: URL {
        switch self {
        case .dev:     return URL(string: "http://localhost:4000")!
        case .staging: return URL(string: "https://staging.api.finflow.app")!
        case .prod:    return URL(string: "https://api.finflow.app")!
        }
    }

    var requiresHTTPS: Bool {
        switch self {
        case .dev: return false
        case .staging, .prod: return true
        }
    }
}

enum AppConfig {
    static let current: AppEnv = {
        #if DEBUG
        return .dev
        #else
        return .prod
        #endif
    }()

    static var baseURL: URL { current.baseURL }
}
