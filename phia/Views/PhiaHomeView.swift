import SwiftUI

struct PhiaHomeView: View {
    @Bindable var viewModel: HomeViewModel
    @State private var searchText = ""

    private let columns = [
        GridItem(.flexible(), spacing: PhiaTheme.gridSpacing),
        GridItem(.flexible(), spacing: PhiaTheme.gridSpacing)
    ]

    var body: some View {
        GeometryReader { proxy in
            let columnWidth = (proxy.size.width - PhiaTheme.horizontalPadding * 2 - PhiaTheme.gridSpacing) / 2

            VStack(spacing: 0) {
                PhiaTopBar(searchText: $searchText)
                    .padding(.horizontal, PhiaTheme.horizontalPadding)
                    .padding(.top, 2)
                    .padding(.bottom, 10)
                    .background(PhiaTheme.background)
                    .zIndex(1)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: PhiaTheme.sectionSpacing) {
                        trendingSection
                        discoverBrandsSection

                        forYouSection(columnWidth: columnWidth)
                            .padding(.horizontal, PhiaTheme.horizontalPadding)
                    }
                    .padding(.top, 4)
                    .padding(.bottom, 24)
                }
                .onScrollGeometryChange(for: CGFloat.self) { geometry in
                    let distance = geometry.contentSize.height
                        - geometry.contentOffset.y
                        - geometry.containerSize.height
                    return max(0, distance)
                } action: { _, distanceFromBottom in
                    viewModel.evaluateScrollPosition(
                        distanceFromBottom: distanceFromBottom,
                        viewportHeight: proxy.size.height
                    )
                }
                .refreshable {
                    await viewModel.pullToRefresh()
                }
            }
            .background(PhiaTheme.background)
        }
        .task {
            await viewModel.bootstrap()
        }
    }

    private var trendingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            PhiaSectionHeader(title: "Trending", showsChevron: true)
                .padding(.horizontal, PhiaTheme.horizontalPadding)

            if viewModel.isLoadingTrending && viewModel.trendingEdits.isEmpty {
                TrendingSectionSkeleton()
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(viewModel.trendingEdits) { edit in
                            TrendingEditCard(edit: edit)
                        }
                    }
                    .padding(.horizontal, PhiaTheme.horizontalPadding)
                }
                .scrollClipDisabled()
            }
        }
    }

    private var discoverBrandsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            PhiaSectionHeader(title: "Discover brands", showsChevron: true)
                .padding(.horizontal, PhiaTheme.horizontalPadding)

            if viewModel.isLoadingBrands && viewModel.brands.isEmpty {
                BrandsSectionSkeleton()
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(viewModel.brands) { brand in
                            BrandCircleView(brand: brand)
                        }
                    }
                    .padding(.horizontal, PhiaTheme.horizontalPadding)
                    .padding(.bottom, 8)
                }
                .scrollClipDisabled()
            }
        }
    }

    @ViewBuilder
    private func forYouSection(columnWidth: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            PhiaSectionHeader(title: "For you")

            if let loadError = viewModel.loadError, viewModel.forYouProducts.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(loadError)
                        .foregroundStyle(.red)
                        .font(.system(size: 14))

                    Button("Retry") {
                        Task { await viewModel.retry() }
                    }
                    .font(.system(size: 14, weight: .semibold))
                }
            } else if viewModel.isLoadingFeed && viewModel.forYouProducts.isEmpty {
                FeedGridSkeleton(columnWidth: columnWidth)
            } else {
                LazyVGrid(columns: columns, spacing: PhiaTheme.gridSpacing + 6) {
                    ForEach(viewModel.forYouProducts) { product in
                        ForYouProductCard(product: product, columnWidth: columnWidth)
                            .task(priority: .userInitiated) {
                                await viewModel.loadNextForYouPageIfNeeded(current: product)
                            }
                    }
                }

                if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
            }
        }
    }
}
