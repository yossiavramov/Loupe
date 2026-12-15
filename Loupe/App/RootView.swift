import SwiftUI

/// Every screen the root navigation stack can push.
enum Route: Hashable {
    case settings
}

/// The app's root: a navigation stack that starts on the selected mode.
struct RootView: View {
    @State private var path: [Route] = []

    var body: some View {
        NavigationStack(path: $path) {
            ModeHomeView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .settings:
                        SettingsView()
                    }
                }
        }
    }
}

#Preview {
    RootView()
        .environment(PhotoAccessModel.preview(.full))
}

#Preview("Right to left") {
    RootView()
        .environment(PhotoAccessModel.preview(.notDetermined))
        .environment(\.layoutDirection, .rightToLeft)
}
