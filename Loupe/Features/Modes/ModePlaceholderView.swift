import SwiftUI

/// Stand-in content for a mode until its stage builds the real screen.
///
/// Without photo access it keeps the same layout, dimmed and disabled, with a
/// message on top.
struct ModePlaceholderView: View {
    let mode: ReviewMode
    let hasPhotoAccess: Bool

    @Environment(\.openURL) private var openURL

    var body: some View {
        comingSoon
            .opacity(hasPhotoAccess ? 1 : 0.3)
            .disabled(!hasPhotoAccess)
            .accessibilityHidden(!hasPhotoAccess)
            .overlay {
                if !hasPhotoAccess { noAccess }
            }
    }

    private var comingSoon: some View {
        ContentUnavailableView {
            Label {
                Text(mode.title)
            } icon: {
                Image(systemName: mode.systemImage)
            }
        } description: {
            if let stage = mode.plannedStage {
                Text("Coming in stage \(stage)")
            } else {
                Text("Coming in a later stage")
            }
        }
    }

    private var noAccess: some View {
        ContentUnavailableView {
            Label("No Access to Photos", systemImage: "photo.badge.exclamationmark")
        } description: {
            Text("Allow Loupe to use your photos in Settings to start reviewing.")
        } actions: {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(.borderedProminent)
        }
        .background(.regularMaterial)
    }
}

#Preview("With access") {
    ModePlaceholderView(mode: .clusters, hasPhotoAccess: true)
}

#Preview("No access") {
    ModePlaceholderView(mode: .clusters, hasPhotoAccess: false)
}

#Preview("No access, right to left") {
    ModePlaceholderView(mode: .clusters, hasPhotoAccess: false)
        .environment(\.layoutDirection, .rightToLeft)
}
