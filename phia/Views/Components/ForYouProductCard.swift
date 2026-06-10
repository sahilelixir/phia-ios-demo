import SwiftUI

struct ForYouProductCard: View {
    let product: Product
    let columnWidth: CGFloat

    private var imageHeight: CGFloat {
        columnWidth / PhiaTheme.productAspectRatio
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                RemoteProductImage(
                    url: product.imageURLValue,
                    mode: .optimized,
                    pixelSize: max(columnWidth, imageHeight) * 2,
                    cornerRadius: PhiaTheme.cardRadius,
                    priority: .high,
                    placeholderColor: product.imagePlaceholderColor
                )
                .frame(width: columnWidth, height: imageHeight)
                .clipShape(RoundedRectangle(cornerRadius: PhiaTheme.cardRadius, style: .continuous))
                .phiaSoftShadow()

                Button(action: {}) {
                    Image(systemName: "bookmark")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(PhiaTheme.primaryText.opacity(0.85))
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
                .phiaGlassShadow()
                .padding(8)
            }

            VStack(alignment: .leading, spacing: PhiaTypography.productInfoSpacing) {
                Text(product.brand)
                    .font(.phiaBrandLabel)
                    .foregroundStyle(PhiaTheme.captionDisabled)
                    .textCase(.uppercase)
                    .lineLimit(1)

                Text(product.name)
                    .font(.phiaProductTitle)
                    .foregroundStyle(PhiaTheme.primaryText)
                    .tracking(PhiaTypography.labelTracking)
                    .lineLimit(1)
                    .truncationMode(.tail)

                Text(product.formattedPrice)
                    .font(.phiaProductPrice)
                    .foregroundStyle(PhiaTheme.primaryText)
            }
        }
    }
}
