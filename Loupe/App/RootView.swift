import SwiftUI

/// Every screen the root navigation stack can push.
enum Route: Hashable {
    case mode(ReviewMode)
    case settings
}

/// The app's root: a navigation stack that starts on the Modes home screen.
struct RootView: View {
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            ModesView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .mode(let mode):
                        ComingSoonView(mode: mode)
                    case .settings:
                        SettingsView()
                    }
                }
        }
    }
}

#Preview {
    RootView()
}

#Preview("Right to left") {
    RootView()
        .environment(\.layoutDirection, .rightToLeft)
}
