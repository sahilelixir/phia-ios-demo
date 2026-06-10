import SwiftUI

@main
struct phiaApp: App {
    init() {
        PhiaFontRegistrar.registerIfNeeded()
        _ = NetworkMonitor.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.light)
        }
    }
}
