import CryptoKit
import ImageIO
import UIKit

enum ImageLoadingMode: String, CaseIterable, Identifiable {
    case naive = "Naive"
    case optimized = "Optimized"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .naive:
            return "No cache · full-res decode"
        case .optimized:
            return "Cache · downsample · prefetch"
        }
    }
}

enum ImageLoadPriority: Comparable {
    case low
    case normal
    case high

    var taskPriority: TaskPriority {
        switch self {
        case .low: return .utility
        case .normal: return .userInitiated
        case .high: return .high
        }
    }
}

actor ImagePipeline {
    static let shared = ImagePipeline()

    private let naiveSession: URLSession
    private let optimizedSession: URLSession
    private let memoryCache = NSCache<NSString, UIImage>()
    private var inFlight: [String: Task<UIImage?, Never>] = [:]
    private var activeDownloads = 0
    private let maxConcurrentDownloads = 10
    private var downloadWaiters: [CheckedContinuation<Void, Never>] = []

    private let fileManager = FileManager.default
    private let diskDirectory: URL

    init() {
        let naiveConfig = URLSessionConfiguration.default
        naiveConfig.urlCache = nil
        naiveConfig.requestCachePolicy = .reloadIgnoringLocalCacheData
        naiveSession = URLSession(configuration: naiveConfig)

        let optimizedConfig = URLSessionConfiguration.default
        optimizedConfig.urlCache = URLCache(
            memoryCapacity: 64 * 1024 * 1024,
            diskCapacity: 256 * 1024 * 1024
        )
        optimizedConfig.requestCachePolicy = .returnCacheDataElseLoad
        optimizedConfig.httpMaximumConnectionsPerHost = 10
        optimizedSession = URLSession(configuration: optimizedConfig)

        memoryCache.countLimit = 240
        memoryCache.totalCostLimit = 96 * 1024 * 1024

        let base = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        diskDirectory = base.appendingPathComponent("PhiaImageDisk", isDirectory: true)
        try? fileManager.createDirectory(at: diskDirectory, withIntermediateDirectories: true)

        Task { @MainActor in
            NotificationCenter.default.addObserver(
                forName: UIApplication.didReceiveMemoryWarningNotification,
                object: nil,
                queue: .main
            ) { _ in
                Task { await ImagePipeline.shared.trimMemoryCache() }
            }
        }
    }

    func cachedImage(
        for url: URL,
        mode: ImageLoadingMode,
        pixelSize: CGFloat
    ) -> UIImage? {
        let key = cacheKey(url: url, mode: mode, pixelSize: pixelSize) as NSString
        if mode == .optimized, let cached = memoryCache.object(forKey: key) {
            return cached
        }
        if mode == .optimized, let diskImage = loadFromDisk(key: key as String) {
            let cost = imageCost(diskImage)
            memoryCache.setObject(diskImage, forKey: key, cost: cost)
            return diskImage
        }
        return nil
    }

    func warmCache(
        urls: [URL],
        mode: ImageLoadingMode,
        pixelSize: CGFloat,
        timeout: TimeInterval
    ) async {
        guard mode == .optimized, !urls.isEmpty else { return }

        await withTaskGroup(of: Void.self) { group in
            for url in urls {
                group.addTask(priority: .high) {
                    _ = await self.image(for: url, mode: mode, pixelSize: pixelSize, priority: .high)
                }
            }
        }

        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            let ready = urls.reduce(into: 0) { count, url in
                if cachedImage(for: url, mode: mode, pixelSize: pixelSize) != nil {
                    count += 1
                }
            }
            if ready >= min(urls.count, 6) { break }
            try? await Task.sleep(for: .milliseconds(50))
        }
    }

    func image(
        for url: URL,
        mode: ImageLoadingMode,
        pixelSize: CGFloat,
        priority: ImageLoadPriority = .normal
    ) async -> UIImage? {
        let key = cacheKey(url: url, mode: mode, pixelSize: pixelSize) as NSString

        if let cached = cachedImage(for: url, mode: mode, pixelSize: pixelSize) {
            return cached
        }

        let flightKey = key as String
        if let existing = inFlight[flightKey] {
            return await existing.value
        }

        let task = Task(priority: priority.taskPriority) {
            await self.loadImage(
                url: url,
                mode: mode,
                pixelSize: pixelSize,
                cacheKey: key,
                priority: priority
            )
        }
        inFlight[flightKey] = task
        let result = await task.value
        inFlight[flightKey] = nil
        return result
    }

    func prefetch(
        urls: [URL],
        mode: ImageLoadingMode,
        pixelSize: CGFloat,
        priority: ImageLoadPriority = .low
    ) {
        guard mode == .optimized else { return }
        for url in urls {
            let key = cacheKey(url: url, mode: mode, pixelSize: pixelSize) as NSString
            if memoryCache.object(forKey: key) != nil { continue }
            if loadFromDisk(key: key as String) != nil { continue }

            Task(priority: priority.taskPriority) {
                _ = await image(for: url, mode: .optimized, pixelSize: pixelSize, priority: priority)
            }
        }
    }

    func cancelLoad(for url: URL, mode: ImageLoadingMode, pixelSize: CGFloat) {
        let flightKey = cacheKey(url: url, mode: mode, pixelSize: pixelSize)
        inFlight[flightKey]?.cancel()
        inFlight[flightKey] = nil
    }

    func trimMemoryCache() {
        memoryCache.removeAllObjects()
    }

    func clearCaches() {
        memoryCache.removeAllObjects()
        optimizedSession.configuration.urlCache?.removeAllCachedResponses()
        inFlight.values.forEach { $0.cancel() }
        inFlight.removeAll()
        try? fileManager.removeItem(at: diskDirectory)
        try? fileManager.createDirectory(at: diskDirectory, withIntermediateDirectories: true)
    }

    private func loadImage(
        url: URL,
        mode: ImageLoadingMode,
        pixelSize: CGFloat,
        cacheKey: NSString,
        priority: ImageLoadPriority
    ) async -> UIImage? {
        if Task.isCancelled { return nil }

        await acquireDownloadSlot(priority: priority)
        defer { releaseDownloadSlot() }

        if Task.isCancelled { return nil }

        let session = mode == .naive ? naiveSession : optimizedSession
        do {
            let (data, _) = try await session.data(from: url)
            if Task.isCancelled { return nil }

            let image: UIImage?
            if mode == .optimized {
                image = await decodeDownsampled(data: data, maxPixelSize: pixelSize * UIScreen.main.scale)
            } else {
                image = UIImage(data: data)
            }

            if mode == .optimized, let image {
                let cost = imageCost(image)
                memoryCache.setObject(image, forKey: cacheKey, cost: cost)
                saveToDisk(data: data, key: cacheKey as String)
            }
            return image
        } catch {
            return nil
        }
    }

    private func decodeDownsampled(data: Data, maxPixelSize: CGFloat) async -> UIImage? {
        await Task.detached(priority: .userInitiated) {
            Self.downsampledImage(data: data, maxPixelSize: maxPixelSize)
        }.value
    }

    private func acquireDownloadSlot(priority: ImageLoadPriority) async {
        if priority == .high {
            activeDownloads += 1
            return
        }

        while activeDownloads >= maxConcurrentDownloads {
            await withCheckedContinuation { continuation in
                downloadWaiters.append(continuation)
            }
        }
        activeDownloads += 1
    }

    private func releaseDownloadSlot() {
        activeDownloads = max(0, activeDownloads - 1)
        if let waiter = downloadWaiters.first {
            downloadWaiters.removeFirst()
            waiter.resume()
        }
    }

    private func loadFromDisk(key: String) -> UIImage? {
        let url = diskFileURL(for: key)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    private func saveToDisk(data: Data, key: String) {
        let url = diskFileURL(for: key)
        try? data.write(to: url, options: .atomic)
    }

    private func diskFileURL(for key: String) -> URL {
        let digest = SHA256.hash(data: Data(key.utf8))
        let name = digest.map { String(format: "%02x", $0) }.joined()
        return diskDirectory.appendingPathComponent(name + ".img")
    }

    private func cacheKey(url: URL, mode: ImageLoadingMode, pixelSize: CGFloat) -> String {
        "\(mode.rawValue)-\(Int(pixelSize))-\(url.absoluteString)"
    }

    private func imageCost(_ image: UIImage) -> Int {
        Int(image.size.width * image.size.height * 4)
    }

    private static func downsampledImage(data: Data, maxPixelSize: CGFloat) -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceShouldCache: false
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, options as CFDictionary) else {
            return UIImage(data: data)
        }
        let downsampleOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, downsampleOptions as CFDictionary) else {
            return UIImage(data: data)
        }
        return UIImage(cgImage: cgImage)
    }
}
