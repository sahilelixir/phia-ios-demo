import Foundation

struct CachedHTTPResponse: Codable {
    let data: Data
    let etag: String?
    let fetchedAt: Date
    let maxAge: TimeInterval
}

actor APIResponseCache {
    static let shared = APIResponseCache()

    private var memory: [String: CachedHTTPResponse] = [:]
    private let fileManager = FileManager.default
    private let directory: URL
    private let memoryLimit = 48

    init() {
        let base = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        directory = base.appendingPathComponent("PhiaAPIResponses", isDirectory: true)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func load(key: String) -> CachedHTTPResponse? {
        if let hit = memory[key] { return hit }

        let fileURL = fileURL(for: key)
        guard let raw = try? Data(contentsOf: fileURL),
              let entry = try? JSONDecoder().decode(CachedHTTPResponse.self, from: raw) else {
            return nil
        }
        remember(key: key, entry: entry)
        return entry
    }

    func store(key: String, response: CachedHTTPResponse) {
        remember(key: key, entry: response)
        if let raw = try? JSONEncoder().encode(response) {
            try? raw.write(to: fileURL(for: key), options: .atomic)
        }
    }

    func etag(for key: String) -> String? {
        load(key: key)?.etag
    }

    func isFresh(key: String) -> Bool {
        guard let entry = load(key: key) else { return false }
        return Date().timeIntervalSince(entry.fetchedAt) < entry.maxAge
    }

    func trimMemory() {
        memory.removeAll(keepingCapacity: true)
    }

    func clearAll() {
        memory.removeAll()
        try? fileManager.removeItem(at: directory)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private func remember(key: String, entry: CachedHTTPResponse) {
        if memory.count >= memoryLimit, let evictKey = memory.keys.first {
            memory.removeValue(forKey: evictKey)
        }
        memory[key] = entry
    }

    private func fileURL(for key: String) -> URL {
        let hashed = key.data(using: .utf8)!
            .base64EncodedString()
            .replacingOccurrences(of: "/", with: "_")
        return directory.appendingPathComponent(hashed + ".json")
    }
}
