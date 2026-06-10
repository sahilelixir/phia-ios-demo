import Foundation
import Observation
import UIKit

@MainActor
@Observable
final class HomeViewModel {
    var trendingEdits: [EditorialEdit] = []
    var brands: [BrandSpotlight] = []
    var forYouProducts: [Product] = []
    var isLoadingTrending = false
    var isLoadingBrands = false
    var isLoadingFeed = false
    var loadError: String?

    private var feedSessionId: String?
    private var nextCursor: String?
    private var hasMore = true
    private var isFetchingPage = false
    private var readAheadPage: PhiaFeedPage?
    private var isPrefetchingReadAhead = false
    private var backgroundTask: Task<Void, Never>?
    private var lastDistanceFromBottom: CGFloat = .infinity
    private var lastViewportHeight: CGFloat = 0
    private var lastScrollEvaluation = Date.distantPast

    private let api = PhiaAPIClient.shared
    private let diskStore = FeedDiskStore.shared
    private let imageMode: ImageLoadingMode = .optimized

    var isLoading: Bool {
        isLoadingFeed || isFetchingPage
    }

    func bootstrap() async {
        guard forYouProducts.isEmpty, trendingEdits.isEmpty else { return }
        loadError = nil
        feedSessionId = nil

        isLoadingTrending = true
        isLoadingBrands = true
        isLoadingFeed = true

        async let trendingTask: Void = refreshTrending(shuffle: false)
        async let brandsTask: Void = refreshBrands(shuffle: false)
        async let feedTask: Void = loadInitialFeed()

        _ = await (trendingTask, brandsTask, feedTask)
        startBackgroundImageWork(priority: .high)
    }

    /// Ends as soon as JSON is on screen — images continue loading in the background.
    func pullToRefresh() async {
        loadError = nil
        feedSessionId = nil
        nextCursor = nil
        hasMore = true
        readAheadPage = nil
        backgroundTask?.cancel()

        async let trendingTask: Void = refreshTrending(shuffle: true)
        async let brandsTask: Void = refreshBrands(shuffle: true)
        async let feedTask: Void = reloadFeedFromScratch()

        _ = await (trendingTask, brandsTask, feedTask)
        // refreshable spinner dismisses here — before images finish.
        startBackgroundImageWork(priority: .high)
    }

    /// Scroll-driven pagination — fires well before the user hits the bottom.
    func evaluateScrollPosition(distanceFromBottom: CGFloat, viewportHeight: CGFloat) {
        guard viewportHeight > 0, !forYouProducts.isEmpty else { return }

        let now = Date()
        guard now.timeIntervalSince(lastScrollEvaluation) > 0.12 else { return }
        lastScrollEvaluation = now

        lastDistanceFromBottom = distanceFromBottom
        lastViewportHeight = viewportHeight

        // ~4.5 screens out: start fetching the next API page in the background.
        let prefetchThreshold = viewportHeight * 4.5
        // ~2.5 screens out: append the buffered page (or fetch now).
        let appendThreshold = viewportHeight * 2.5

        if distanceFromBottom < prefetchThreshold {
            Task { await prefetchReadAheadPage() }
        }
        if distanceFromBottom < appendThreshold {
            Task { await appendNextFeedPage() }
        }
    }

    /// Backup trigger for cells that appear near the end (LazyVGrid lifecycle).
    func loadNextForYouPageIfNeeded(current product: Product) async {
        guard let index = forYouProducts.firstIndex(of: product) else { return }
        let itemsRemaining = forYouProducts.count - index
        if itemsRemaining <= 16 {
            Task { await prefetchReadAheadPage() }
        }
        if itemsRemaining <= 8 {
            await appendNextFeedPage()
        }
    }

    func retry() async {
        backgroundTask?.cancel()
        trendingEdits = []
        brands = []
        forYouProducts = []
        feedSessionId = nil
        nextCursor = nil
        hasMore = true
        readAheadPage = nil
        await bootstrap()
    }

    private func loadInitialFeed() async {
        defer { isLoadingFeed = false }

        do {
            let page = try await api.fetchForYouFeed(cursor: nil, sessionId: feedSessionId)
            applyFeedPage(page, reset: true)
            Task { await prefetchReadAheadPage() }
        } catch {
            loadError = error.localizedDescription
        }
    }

    private func reloadFeedFromScratch() async {
        do {
            let page = try await api.fetchForYouFeed(cursor: nil, sessionId: nil)
            applyFeedPage(page, reset: true)
        } catch {
            loadError = error.localizedDescription
        }
    }

    private func refreshTrending(shuffle: Bool) async {
        defer { isLoadingTrending = false }
        do {
            trendingEdits = try await api.fetchTrending(shuffle: shuffle)
        } catch {
            if trendingEdits.isEmpty {
                loadError = error.localizedDescription
            }
        }
    }

    private func refreshBrands(shuffle: Bool) async {
        defer { isLoadingBrands = false }
        do {
            brands = try await api.fetchBrands(shuffle: shuffle)
        } catch {
            if brands.isEmpty {
                loadError = error.localizedDescription
            }
        }
    }

    private func appendNextFeedPage() async {
        guard hasMore, !isFetchingPage else { return }
        isFetchingPage = true
        defer { isFetchingPage = false }

        if let cached = readAheadPage {
            readAheadPage = nil
            applyFeedPage(cached, reset: false)
            prefetchImagesInBackground(
                urls: cached.items.compactMap(\.imageURLValue),
                priority: .normal
            )
            Task { await prefetchReadAheadPage() }
            Task { await persistSnapshot() }
            return
        }

        do {
            let page = try await api.fetchForYouFeed(cursor: nextCursor, sessionId: feedSessionId)
            applyFeedPage(page, reset: false)
            prefetchImagesInBackground(
                urls: page.items.compactMap(\.imageURLValue),
                priority: .normal
            )
            Task { await prefetchReadAheadPage() }
            Task { await persistSnapshot() }
        } catch {
            if forYouProducts.isEmpty {
                loadError = error.localizedDescription
            }
        }
    }

    private func prefetchReadAheadPage() async {
        guard hasMore, readAheadPage == nil, !isPrefetchingReadAhead else { return }
        guard let cursor = nextCursor, let session = feedSessionId else { return }

        isPrefetchingReadAhead = true
        defer { isPrefetchingReadAhead = false }

        do {
            let page = try await api.fetchForYouFeed(cursor: cursor, sessionId: session)
            guard !page.items.isEmpty else {
                hasMore = false
                return
            }
            readAheadPage = page
            prefetchImagesInBackground(
                urls: page.items.compactMap(\.imageURLValue),
                priority: .normal
            )
            await appendReadAheadIfUserIsClose()
        } catch {
            // Best-effort read-ahead.
        }
    }

    /// If the next page finished loading while the user is still scrolling toward it, append immediately.
    private func appendReadAheadIfUserIsClose() async {
        guard readAheadPage != nil, lastViewportHeight > 0 else { return }
        let appendThreshold = lastViewportHeight * 3.5
        guard lastDistanceFromBottom < appendThreshold else { return }
        await appendNextFeedPage()
    }

    private func applyFeedPage(_ page: PhiaFeedPage, reset: Bool) {
        guard !page.items.isEmpty else {
            hasMore = false
            return
        }

        feedSessionId = page.sessionId
        if reset {
            forYouProducts = page.items
        } else {
            let existingIDs = Set(forYouProducts.map(\.id))
            let uniqueNew = page.items.filter { !existingIDs.contains($0.id) }
            forYouProducts.append(contentsOf: uniqueNew)
        }
        nextCursor = page.nextCursor
        hasMore = page.hasMore
    }

    /// Runs after refresh/bootstrap completes — never blocks the pull-to-refresh spinner.
    private func startBackgroundImageWork(priority: ImageLoadPriority) {
        backgroundTask?.cancel()
        backgroundTask = Task {
            let trendingURLs = trendingEdits.flatMap(\.imageURLs)
            let brandURLs = brands.compactMap(\.imageURL)
            let feedURLs = forYouProducts.compactMap(\.imageURLValue)

            prefetchImagesInBackground(urls: trendingURLs + brandURLs, priority: priority)
            prefetchImagesInBackground(urls: feedURLs, priority: priority)

            await prefetchReadAheadPage()
            guard !Task.isCancelled else { return }
            await persistSnapshot()
        }
    }

    private func prefetchImagesInBackground(urls: [URL], priority: ImageLoadPriority) {
        guard !urls.isEmpty else { return }
        let pixelSize = feedImagePixelSize()
        Task(priority: priority.taskPriority) {
            await ImagePipeline.shared.prefetch(
                urls: urls,
                mode: imageMode,
                pixelSize: pixelSize,
                priority: priority
            )
        }
    }

    private func persistSnapshot() async {
        guard let session = feedSessionId, !forYouProducts.isEmpty else { return }
        let snapshot = HomeFeedSnapshot(
            feedSessionId: session,
            trending: trendingEdits,
            brands: brands,
            products: forYouProducts,
            nextCursor: nextCursor,
            hasMore: hasMore,
            savedAt: Date()
        )
        await diskStore.saveSnapshot(snapshot)
    }

    private func feedImagePixelSize() -> CGFloat {
        let screenWidth = UIScreen.main.bounds.width
        let columnWidth = (screenWidth - PhiaTheme.horizontalPadding * 2 - PhiaTheme.gridSpacing) / 2
        let imageHeight = columnWidth / PhiaTheme.productAspectRatio
        return max(columnWidth, imageHeight) * 2
    }
}
