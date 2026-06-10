import SwiftUI

struct BrandCircleView: View {
    let brand: BrandSpotlight

    private let size = PhiaTheme.brandCircleSize

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottom) {
                ZStack {
                    RemoteProductImage(
                        url: brand.imageURL,
                        mode: .optimized,
                        pixelSize: size * 2
                    )
                    .frame(width: size, height: size)
                    .clipShape(Circle())

                    Circle()
                        .fill(Color.black.opacity(0.28))

                    Text(displayName)
                        .font(brandFont)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.65)
                        .padding(.horizontal, 6)
                }
                .frame(width: size, height: size)
                .overlay {
                    Circle()
                        .strokeBorder(borderColor, lineWidth: borderWidth)
                }

                if let badge = brand.badge {
                    BrandBadgeView(badge: badge)
                        .offset(y: size * 0.14)
                }
            }
            .frame(width: size + 8, height: size + 18)
        }
    }

    private var borderColor: Color {
        brand.badge?.color ?? PhiaTheme.brandBorderNeutral
    }

    private var borderWidth: CGFloat {
        brand.badge == nil ? 1 : 2
    }

    private var displayName: String {
        let upper = brand.name.uppercased()
        if upper.count <= 14 { return upper }
        return brand.name
    }

    private var brandFont: Font {
        if brand.name == "Quince" {
            return PhiaFonts.brandCircleTitleLarge
        }
        if brand.name.count > 12 {
            return PhiaFonts.brandCircleTitleCompact
        }
        return PhiaFonts.brandCircleTitle
    }
}

private struct BrandBadgeView: View {
    let badge: BrandSpotlight.Badge

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: badge.systemImage)
                .font(.system(size: 8, weight: .bold))
            Text(badge.label)
                .font(PhiaFontRegistrar.sansMedium(size: 10))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(badge.color)
        .clipShape(Capsule())
        .shadow(color: badge.color.opacity(0.35), radius: 3, y: 1)
    }
}
