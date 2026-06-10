import CoreText
import SwiftUI
import UIKit

enum PhiaFontRegistrar {
    private static var didRegister = false
    private(set) static var serifPostScriptName: String?

    static func registerIfNeeded() {
        guard !didRegister else { return }
        didRegister = true

        let files = [
            "GT-Super-Display-Light",
            "GT-Super-Display-Light-Italic",
            "PPNeueMontreal-Medium",
            "PPNeueMontreal-Regular"
        ]

        for file in files {
            guard let url = Bundle.main.url(forResource: file, withExtension: "ttf")
                ?? Bundle.main.url(forResource: file, withExtension: "ttf", subdirectory: "Fonts") else {
                continue
            }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }

        for candidate in ["GTSuperDisplay-Light"] {
            if UIFont(name: candidate, size: 12) != nil {
                serifPostScriptName = candidate
                break
            }
        }
    }

    static func serif(size: CGFloat) -> Font {
        registerIfNeeded()
        if let name = serifPostScriptName {
            return .custom(name, size: size)
        }
        return .system(size: size, weight: .light, design: .serif)
    }

    static func sansMedium(size: CGFloat) -> Font {
        registerIfNeeded()
        if UIFont(name: "PPNeueMontreal-Medium", size: size) != nil {
            return .custom("PPNeueMontreal-Medium", size: size)
        }
        return .system(size: size, weight: .medium)
    }

    static func sansRegular(size: CGFloat) -> Font {
        registerIfNeeded()
        if UIFont(name: "PPNeueMontreal-Regular", size: size) != nil {
            return .custom("PPNeueMontreal-Regular", size: size)
        }
        return .system(size: size, weight: .regular)
    }
}
