import SwiftUI

/// A debug screen listed under "Test Screens" on the Developer screen.
struct DeveloperTestScreen: Identifiable {
    let id = UUID()
    let title: LocalizedStringResource
    let systemImage: String
    let makeView: @MainActor () -> AnyView

    init<Content: View>(
        _ title: LocalizedStringResource,
        systemImage: String,
        @ViewBuilder content: @escaping @MainActor () -> Content
    ) {
        self.title = title
        self.systemImage = systemImage
        self.makeView = { AnyView(content()) }
    }
}

extension DeveloperTestScreen {
    /// Every test screen, in order. To register a new one, add one line here,
    /// for example:
    /// `DeveloperTestScreen("Thumbnail Grid", systemImage: "square.grid.3x3") { ThumbnailGridTestView() }`
    static let all: [DeveloperTestScreen] = [
        DeveloperTestScreen("No Photo Access State", systemImage: "photo.badge.exclamationmark") {
            ModePlaceholderView(mode: .sideBySide, hasPhotoAccess: false)
        },
    ]
}
