import SwiftUI

/// Every screen the root navigation stack can push.
enum Route: Hashable {
    case settings
}

/// The app's root: a navigation stack that starts on the selected mode.
struct RootView: View {
    @State private var path: [Route] = []
    @Environment(PhotoAccessModel.self) private var photoAccess
    @Environment(LibraryModel.self) private var library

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
        .task(id: photoAccess.status.canRead) {
            // Loads the library and watches it while Loupe can read it.
            // Losing access cancels the task, which stops watching.
            if photoAccess.status.canRead { await library.run() }
        }
    }
}

#Preview {
    RootView()
        .environment(PhotoAccessModel.preview(.full))
        .environment(LibraryModel.preview())
}

#Preview("Right to left") {
    RootView()
        .environment(PhotoAccessModel.preview(.notDetermined))
        .environment(LibraryModel.preview())
        .environment(\.layoutDirection, .rightToLeft)
}
