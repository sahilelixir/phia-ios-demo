import SwiftUI

struct TrendingEditCard: View {
    let edit: EditorialEdit

    private let cardWidth: CGFloat = 228
    private let collageHeight: CGFloat = 154

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            editCollage
                .frame(width: cardWidth, height: collageHeight)
                .clipShape(RoundedRectangle(cornerRadius: PhiaTheme.cardRadius, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(edit.title)
                    .font(.phiaEditTitle)
                    .foregroundStyle(PhiaTheme.primaryText)
                    .tracking(PhiaTypography.labelTracking)
                    .lineLimit(1)

                Text("\(edit.itemCount) items")
                    .font(PhiaFonts.editMeta)
                    .foregroundStyle(PhiaTheme.secondaryText)
            }
        }
        .frame(width: cardWidth, alignment: .leading)
    }

    @ViewBuilder
    private var editCollage: some View {
        if edit.imageURLs.count >= 3 {
            HStack(spacing: 3) {
                RemoteProductImage(
                    url: edit.imageURLs[0],
                    mode: .optimized,
                    pixelSize: collageHeight * 2
                )
                .frame(width: cardWidth * 0.62, height: collageHeight)

                VStack(spacing: 3) {
                    RemoteProductImage(
                        url: edit.imageURLs[1],
                        mode: .optimized,
                        pixelSize: collageHeight
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    RemoteProductImage(
                        url: edit.imageURLs[2],
                        mode: .optimized,
                        pixelSize: collageHeight
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(width: cardWidth * 0.36, height: collageHeight)
            }
        } else if let url = edit.imageURLs.first {
            RemoteProductImage(url: url, mode: .optimized, pixelSize: collageHeight * 2)
                .frame(width: cardWidth, height: collageHeight)
        } else {
            PhiaTheme.skeleton
        }
    }
}
