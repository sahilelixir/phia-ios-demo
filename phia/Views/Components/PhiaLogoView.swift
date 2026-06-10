import SwiftUI

struct PhiaLogoView: View {
    var width: CGFloat = 48
    var height: CGFloat = 26

    var body: some View {
        Image("phia-logo")
            .resizable()
            .scaledToFit()
            .frame(width: width, height: height)
            .accessibilityLabel("Phia")
    }
}
