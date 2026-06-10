import SwiftUI

struct ShimmerView: View {
    @State private var phase: CGFloat = -0.6

    var body: some View {
        LinearGradient(
            colors: [
                PhiaTheme.skeleton,
                Color.white.opacity(0.55),
                PhiaTheme.skeleton
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
        .scaleEffect(x: 2.5, y: 1)
        .offset(x: phase * 200)
        .onAppear {
            withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) {
                phase = 0.6
            }
        }
    }
}
