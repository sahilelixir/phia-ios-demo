import SwiftUI

struct PhiaSplashView: View {
    let onFinished: () -> Void

    @State private var logoScale: CGFloat = 0.86
    @State private var logoOpacity: Double = 0
    @State private var containerOpacity: Double = 1

    private let logoWidth: CGFloat = 120
    private let logoHeight: CGFloat = 65

    var body: some View {
        ZStack {
            PhiaTheme.background
                .ignoresSafeArea()

            PhiaLogoView(width: logoWidth, height: logoHeight)
                .scaleEffect(logoScale)
                .opacity(logoOpacity)
        }
        .opacity(containerOpacity)
        .onAppear {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.78)) {
                logoScale = 1
                logoOpacity = 1
            }

            Task {
                try? await Task.sleep(for: .milliseconds(900))
                withAnimation(.easeInOut(duration: 0.42)) {
                    containerOpacity = 0
                }
                try? await Task.sleep(for: .milliseconds(420))
                onFinished()
            }
        }
    }
}
