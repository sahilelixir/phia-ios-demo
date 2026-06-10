import SwiftUI

enum PhiaTheme {
    static let background = Color.white
    static let primaryText = Color.black
    static let secondaryText = Color(red: 0.46, green: 0.46, blue: 0.46)
    static let tertiaryText = Color(red: 0.74, green: 0.74, blue: 0.74)
    static let captionDisabled = Color(red: 0.686, green: 0.686, blue: 0.686)
    static let skeleton = Color(red: 0.94, green: 0.94, blue: 0.94)
    static let tabSelectionFill = Color(red: 0.93, green: 0.93, blue: 0.93)
    static let tabSelected = Color(red: 0.09, green: 0.09, blue: 0.09)
    static let tabUnselected = Color(red: 0.58, green: 0.58, blue: 0.58)
    static let badgeHot = Color(red: 0.98, green: 0.52, blue: 0.12)
    static let badgeSale = Color(red: 0.93, green: 0.28, blue: 0.32)
    static let badgeOff = Color(red: 0.28, green: 0.48, blue: 0.92)
    static let brandBorderNeutral = Color(red: 0.88, green: 0.88, blue: 0.88)

    static let horizontalPadding: CGFloat = 16
    static let sectionSpacing: CGFloat = 22
    static let cardRadius: CGFloat = 14
    static let gridSpacing: CGFloat = 10
    static let productAspectRatio: CGFloat = 4 / 5
    static let brandCircleSize: CGFloat = 76
    static let barControlHeight: CGFloat = 36
    static let barIconSize: CGFloat = 16
}

extension Font {
    // Product card only — do not route other UI through these.
    static var phiaSectionTitle: Font { PhiaFonts.sectionTitle }
    static var phiaEditTitle: Font { PhiaFonts.editTitle }
    static var phiaBrandLabel: Font { PhiaProductFonts.captionMonoXS }
    static var phiaProductTitle: Font { PhiaProductFonts.labelSM }
    static var phiaProductPrice: Font { PhiaProductFonts.paraXS }
}

extension View {
    func phiaGlassShadow() -> some View {
        shadow(color: .black.opacity(0.07), radius: 10, x: 0, y: 3)
    }

    func phiaSoftShadow() -> some View {
        shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
    }
}

extension BrandSpotlight.Badge {
    var color: Color {
        switch self {
        case .hot: return PhiaTheme.badgeHot
        case .sale: return PhiaTheme.badgeSale
        case .amountOff: return PhiaTheme.badgeOff
        }
    }
}
