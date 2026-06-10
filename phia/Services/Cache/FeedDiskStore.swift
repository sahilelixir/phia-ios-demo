import Foundation

struct HomeFeedSnapshot: Codable {
    var feedSessionId: String
    var trending: [EditorialEdit]
    var brands: [BrandSpotlight]
    var products: [Product]
    var nextCursor: String?
    var hasMore: Bool
    var savedAt: Date
}

actor FeedDiskStore {
    static let shared = FeedDiskStore()

    private let fileManager = FileManager.default
    private let fileURL: URL

    init() {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let folder = base.appendingPathComponent("PhiaFeed", isDirectory: true)
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("home_snapshot.json")
    }

    func loadSnapshot() -> HomeFeedSnapshot? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(HomeFeedSnapshot.self, from: data)
    }

    func saveSnapshot(_ snapshot: HomeFeedSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    func clear() {
        try? fileManager.removeItem(at: fileURL)
    }
}
