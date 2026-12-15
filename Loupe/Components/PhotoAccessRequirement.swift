import SwiftUI

extension View {
    /// Shows this view only when Loupe can read the photo library.
    ///
    /// Without access the view keeps its layout, dimmed and disabled, with a
    /// message on top that fits the reason: a button that asks for access,
    /// a button that opens the Settings app, or an explanation when access
    /// is restricted.
    func requiresPhotoAccess() -> some View {
        modifier(PhotoAccessRequirement())
    }
}

private struct PhotoAccessRequirement: ViewModifier {
    @Environment(PhotoAccessModel.self) private var photoAccess

    func body(content: Content) -> some View {
        let canRead = photoAccess.status.canRead
        content
            .opacity(canRead ? 1 : 0.3)
            .disabled(!canRead)
            .accessibilityHidden(!canRead)
            .overlay {
                if !canRead { NoPhotoAccessView(status: photoAccess.status) }
            }
    }
}

/// The message shown on top of a screen that needs photo access.
private struct NoPhotoAccessView: View {
    let status: PhotoAccessStatus

    @Environment(PhotoAccessModel.self) private var photoAccess
    @Environment(\.openURL) private var openURL

    var body: some View {
        Group {
            switch status {
            case .notDetermined: askForAccess
            case .restricted: restricted
            case .denied, .full, .limited: denied
            }
        }
        .background(.regularMaterial)
    }

    private var askForAccess: some View {
        ContentUnavailableView {
            Label("Review Your Photos", systemImage: "photo.on.rectangle.angled")
        } description: {
            Text("Loupe shows your photos and videos so you can decide what to keep. Nothing is deleted unless you confirm it.")
                .balancedLines()
        } actions: {
            Button("Allow Access") {
                Task { await photoAccess.requestAccess() }
            }
            .buttonStyle(.loupeProminent)
        }
    }

    private var denied: some View {
        ContentUnavailableView {
            Label("No Access to Photos", systemImage: "photo.badge.exclamationmark")
        } description: {
            Text("Allow Loupe to use your photos in Settings to start reviewing.")
                .balancedLines()
        } actions: {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(.loupeProminent)
        }
    }

    private var restricted: some View {
        ContentUnavailableView {
            Label("Photo Access Is Restricted", systemImage: "lock")
        } description: {
            Text("This device doesn't allow Loupe to use photos. Screen Time or a device management profile may be blocking it.")
                .balancedLines()
        }
    }
}

#Preview("Not asked yet") {
    Text(verbatim: "Content").requiresPhotoAccess()
        .environment(PhotoAccessModel.preview(.notDetermined))
        .environment(LibraryModel.preview())
}

#Preview("Denied") {
    Text(verbatim: "Content").requiresPhotoAccess()
        .environment(PhotoAccessModel.preview(.denied))
        .environment(LibraryModel.preview())
}

#Preview("Restricted, right to left") {
    Text(verbatim: "Content").requiresPhotoAccess()
        .environment(PhotoAccessModel.preview(.restricted))
        .environment(LibraryModel.preview())
        .environment(\.layoutDirection, .rightToLeft)
}
