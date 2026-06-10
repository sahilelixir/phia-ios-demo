import Foundation

actor PhiaAPIClient {
    static let shared = PhiaAPIClient()

    private let session: URLSession
    private let decoder: JSONDecoder
    private let cache = APIResponseCache.shared
    private var inFlight: [String: Task<Data, Error>] = [:]

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = PhiaAPIConfiguration.requestTimeout
        config.timeoutIntervalForResource = PhiaAPIConfiguration.requestTimeout
        config.waitsForConnectivity = true
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.httpMaximumConnectionsPerHost = 6
        config.urlCache = URLCache(
            memoryCapacity: 2 * 1024 * 1024,
            diskCapacity: 20 * 1024 * 1024
        )
        session = URLSession(configuration: config)
        decoder = JSONDecoder()
    }

    func fetchTrending(shuffle: Bool = false) async throws -> [EditorialEdit] {
        var query: [URLQueryItem] = []
        if shuffle {
            query.append(URLQueryItem(name: "shuffle", value: "1"))
        }
        let cacheKey = shuffle ? "trending-\(UUID().uuidString)" : "trending"
        let envelope: PhiaAPIEnvelope<[PhiaEditorialEditDTO]> = try await get(
            path: "/v1/home/trending",
            query: query,
            cacheKey: cacheKey,
            maxAge: shuffle ? 0 : (PhiaAPIConfiguration.cacheTTL[.trending] ?? 120)
        )
        return envelope.data.map { $0.toModel() }
    }

    func fetchBrands(shuffle: Bool = false) async throws -> [BrandSpotlight] {
        var query: [URLQueryItem] = []
        if shuffle {
            query.append(URLQueryItem(name: "shuffle", value: "1"))
        }
        let cacheKey = shuffle ? "brands-\(UUID().uuidString)" : "brands"
        let envelope: PhiaAPIEnvelope<[PhiaBrandSpotlightDTO]> = try await get(
            path: "/v1/home/brands",
            query: query,
            cacheKey: cacheKey,
            maxAge: shuffle ? 0 : (PhiaAPIConfiguration.cacheTTL[.brands] ?? 120)
        )
        return envelope.data.map { $0.toModel() }
    }

    func fetchForYouFeed(cursor: String?, sessionId: String?) async throws -> PhiaFeedPage {
        var query: [URLQueryItem] = [
            URLQueryItem(name: "limit", value: String(PhiaAPIConfiguration.feedPageSize))
        ]
        if let cursor {
            query.append(URLQueryItem(name: "cursor", value: cursor))
        }
        if let sessionId {
            query.append(URLQueryItem(name: "session", value: sessionId))
        }

        let envelope: PhiaAPIEnvelope<[Product]> = try await get(
            path: "/v1/feed/for-you",
            query: query,
            cacheKey: nil,
            maxAge: 0
        )

        guard let resolvedSession = envelope.meta?.sessionId else {
            throw PhiaAPIError.decodingFailed
        }

        return PhiaFeedPage(
            items: envelope.data,
            nextCursor: envelope.meta?.nextCursor,
            hasMore: envelope.meta?.hasMore ?? false,
            sessionId: resolvedSession
        )
    }

    private func get<T: Decodable>(
        path: String,
        query: [URLQueryItem] = [],
        cacheKey: String?,
        maxAge: TimeInterval
    ) async throws -> T {
        let data = try await fetchData(
            path: path,
            query: query,
            cacheKey: cacheKey,
            maxAge: maxAge
        )

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw PhiaAPIError.decodingFailed
        }
    }

    private func fetchData(
        path: String,
        query: [URLQueryItem],
        cacheKey: String?,
        maxAge: TimeInterval
    ) async throws -> Data {
        let queryKey = query.map { "\($0.name)=\($0.value ?? "")" }.joined(separator: "&")
        let flightKey = cacheKey ?? "\(path)?\(queryKey)"

        if let existing = inFlight[flightKey] {
            return try await existing.value
        }

        let task = Task<Data, Error> {
            try await self.performRequest(
                path: path,
                query: query,
                cacheKey: cacheKey,
                maxAge: maxAge
            )
        }
        inFlight[flightKey] = task

        defer { inFlight[flightKey] = nil }

        return try await task.value
    }

    private func performRequest(
        path: String,
        query: [URLQueryItem],
        cacheKey: String?,
        maxAge: TimeInterval
    ) async throws -> Data {
        let url = try buildURL(path: path, query: query)
        let canCache = cacheKey != nil && maxAge > 0
        let etag = canCache ? await cache.etag(for: cacheKey!) : nil

        var lastError: Error = PhiaAPIError.emptyResponse

        for attempt in 0..<PhiaAPIConfiguration.maxRetryAttempts {
            if attempt > 0 {
                let delay = PhiaAPIConfiguration.retryBaseDelay * pow(2, Double(attempt - 1))
                try await Task.sleep(for: .milliseconds(Int(delay * 1000)))
            }

            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.cachePolicy = canCache ? .useProtocolCachePolicy : .reloadIgnoringLocalCacheData
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            request.setValue("phia-demo-ios/1.0", forHTTPHeaderField: "User-Agent")
            if let etag {
                request.setValue(etag, forHTTPHeaderField: "If-None-Match")
            }

            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw PhiaAPIError.emptyResponse
                }

                if canCache,
                   http.statusCode == 304,
                   let cached = await cache.load(key: cacheKey!) {
                    return cached.data
                }

                guard (200...299).contains(http.statusCode) else {
                    if http.statusCode >= 500, attempt < PhiaAPIConfiguration.maxRetryAttempts - 1 {
                        lastError = PhiaAPIError.badStatus(http.statusCode)
                        continue
                    }
                    throw PhiaAPIError.badStatus(http.statusCode)
                }

                guard !data.isEmpty else {
                    throw PhiaAPIError.emptyResponse
                }

                if canCache, let cacheKey {
                    let responseETag = http.value(forHTTPHeaderField: "ETag")
                    await cache.store(
                        key: cacheKey,
                        response: CachedHTTPResponse(
                            data: data,
                            etag: responseETag,
                            fetchedAt: Date(),
                            maxAge: maxAge
                        )
                    )
                }
                return data
            } catch is CancellationError {
                throw PhiaAPIError.emptyResponse
            } catch let error as PhiaAPIError {
                lastError = error
                if case .badStatus(let code) = error, code >= 500,
                   attempt < PhiaAPIConfiguration.maxRetryAttempts - 1 {
                    continue
                }
                throw error
            } catch {
                lastError = error
                if (error as NSError).domain == NSURLErrorDomain,
                   attempt < PhiaAPIConfiguration.maxRetryAttempts - 1 {
                    continue
                }
                throw error
            }
        }

        if let cacheKey, let cached = await cache.load(key: cacheKey) {
            return cached.data
        }

        throw lastError
    }

    private func buildURL(path: String, query: [URLQueryItem]) throws -> URL {
        let trimmedPath = path.hasPrefix("/") ? String(path.dropFirst()) : path
        guard var components = URLComponents(
            url: PhiaAPIConfiguration.baseURL.appending(path: trimmedPath),
            resolvingAgainstBaseURL: false
        ) else {
            throw PhiaAPIError.invalidURL
        }
        if !query.isEmpty {
            components.queryItems = query
        }
        guard let url = components.url else {
            throw PhiaAPIError.invalidURL
        }
        return url
    }
}
