import SwiftUI

/// Product card fonts are defined separately and should not be changed.
enum PhiaProductFonts {
    static var captionMonoXS: Font {
        .system(size: 12, weight: .regular, design: .monospaced)
    }

    static var labelSM: Font {
        .custom("PPNeueMontreal-Medium", size: 14)
    }

    static var paraXS: Font {
        .custom("PPNeueMontreal-Regular", size: 12)
    }
}

enum PhiaFonts {
    /// Section headers: Trending, Discover brands, For you
    static var sectionTitle: Font {
        PhiaFontRegistrar.serif(size: 22)
    }

    static var editTitle: Font {
        PhiaFontRegistrar.sansMedium(size: 14)
    }

    static var editMeta: Font {
        PhiaFontRegistrar.sansRegular(size: 13)
    }

    static var brandCircleTitle: Font {
        PhiaFontRegistrar.sansMedium(size: 10)
    }

    static var brandCircleTitleLarge: Font {
        PhiaFontRegistrar.serif(size: 15)
    }

    static var brandCircleTitleCompact: Font {
        PhiaFontRegistrar.sansMedium(size: 8)
    }
}

enum PhiaTypography {
    static let labelTracking: CGFloat = 0.1
    static let productInfoSpacing: CGFloat = 4
}
