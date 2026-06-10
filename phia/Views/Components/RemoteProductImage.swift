import SwiftUI

struct RemoteProductImage: View {
    let url: URL?
    let mode: ImageLoadingMode
    let pixelSize: CGFloat
    var cornerRadius: CGFloat = 0
    var priority: ImageLoadPriority = .normal
    var placeholderColor: Color = PhiaTheme.skeleton

    @State private var image: UIImage?
    @State private var showSpinner = false

    var body: some View {
        ZStack {
            placeholderColor

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity)
            } else if showSpinner {
                ShimmerView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .animation(.easeOut(duration: 0.18), value: image != nil)
        .task(id: taskID, priority: priority.taskPriority) {
            await load()
        }
    }

    private var taskID: String {
        "\(mode.rawValue)-\(url?.absoluteString ?? "")-\(Int(pixelSize))-\(priority)"
    }

    private func load() async {
        guard let url else {
            image = nil
            showSpinner = false
            return
        }

        let targetSize = max(pixelSize, 360)

        if let cached = await ImagePipeline.shared.cachedImage(
            for: url,
            mode: mode,
            pixelSize: targetSize
        ) {
            image = cached
            showSpinner = false
            return
        }

        showSpinner = false
        try? await Task.sleep(for: .milliseconds(120))
        if image == nil, !Task.isCancelled {
            showSpinner = true
        }

        let loaded = await ImagePipeline.shared.image(
            for: url,
            mode: mode,
            pixelSize: targetSize,
            priority: priority
        )

        guard !Task.isCancelled else { return }
        image = loaded
        showSpinner = false
    }
}
