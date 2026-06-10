import SwiftUI

struct TrendingSectionSkeleton: View {
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: 8) {
                        ShimmerView()
                            .frame(width: 228, height: 154)
                            .clipShape(RoundedRectangle(cornerRadius: PhiaTheme.cardRadius, style: .continuous))

                        ShimmerView()
                            .frame(width: 140, height: 12)
                            .clipShape(Capsule())

                        ShimmerView()
                            .frame(width: 72, height: 10)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal, PhiaTheme.horizontalPadding)
        }
        .scrollClipDisabled()
    }
}

struct BrandsSectionSkeleton: View {
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(0..<6, id: \.self) { _ in
                    VStack(spacing: 8) {
                        ShimmerView()
                            .frame(width: PhiaTheme.brandCircleSize, height: PhiaTheme.brandCircleSize)
                            .clipShape(Circle())
                    }
                    .frame(width: PhiaTheme.brandCircleSize + 8)
                }
            }
            .padding(.horizontal, PhiaTheme.horizontalPadding)
            .padding(.bottom, 8)
        }
        .scrollClipDisabled()
    }
}

struct FeedGridSkeleton: View {
    let columnWidth: CGFloat

    private var imageHeight: CGFloat {
        columnWidth / PhiaTheme.productAspectRatio
    }

    var body: some View {
        LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: PhiaTheme.gridSpacing),
                GridItem(.flexible(), spacing: PhiaTheme.gridSpacing)
            ],
            spacing: PhiaTheme.gridSpacing + 6
        ) {
            ForEach(0..<6, id: \.self) { _ in
                VStack(alignment: .leading, spacing: 8) {
                    ShimmerView()
                        .frame(width: columnWidth, height: imageHeight)
                        .clipShape(RoundedRectangle(cornerRadius: PhiaTheme.cardRadius, style: .continuous))

                    ShimmerView()
                        .frame(width: columnWidth * 0.45, height: 10)
                        .clipShape(Capsule())

                    ShimmerView()
                        .frame(width: columnWidth * 0.8, height: 12)
                        .clipShape(Capsule())

                    ShimmerView()
                        .frame(width: columnWidth * 0.3, height: 10)
                        .clipShape(Capsule())
                }
            }
        }
    }
}
