import Foundation

enum PhiaAPIConfiguration {
    static var baseURL: URL {
        if let value = Bundle.main.object(forInfoDictionaryKey: "PHIA_API_BASE_URL") as? String,
           let url = URL(string: value), !value.isEmpty {
            return url
        }
        return URL(string: "https://phia-mock-backend.onrender.com")!
    }

    static let feedPageSize = 24
    static let requestTimeout: TimeInterval = 45
    static let maxRetryAttempts = 3
    static let retryBaseDelay: TimeInterval = 0.6

    /// How long disk-cached API payloads stay fresh before background refresh.
    static let cacheTTL: [CacheBucket: TimeInterval] = [
        .trending: 120,
        .brands: 120,
        .feedPage: 60
    ]

    enum CacheBucket: String {
        case trending
        case brands
        case feedPage
    }
}
