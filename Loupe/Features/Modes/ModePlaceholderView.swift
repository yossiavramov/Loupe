import SwiftUI

/// Stand-in content for a mode until its stage builds the real screen.
///
/// Without photo access it keeps the same layout, dimmed and disabled, with a
/// message on top (see `requiresPhotoAccess()`).
struct ModePlaceholderView: View {
    let mode: ReviewMode

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(mode.title)
            } icon: {
                Image(systemName: mode.systemImage)
            }
        } description: {
            if let stage = mode.plannedStage {
                Text("Coming in stage \(stage)")
                    .balancedLines()
            } else {
                Text("Coming in a later stage")
                    .balancedLines()
            }
        }
        .requiresPhotoAccess()
    }
}

#Preview("With access") {
    ModePlaceholderView(mode: .clusters)
        .environment(PhotoAccessModel.preview(.full))
        .environment(LibraryModel.preview())
}

#Preview("Not asked yet") {
    ModePlaceholderView(mode: .clusters)
        .environment(PhotoAccessModel.preview(.notDetermined))
        .environment(LibraryModel.preview())
}

#Preview("Denied, right to left") {
    ModePlaceholderView(mode: .clusters)
        .environment(PhotoAccessModel.preview(.denied))
        .environment(LibraryModel.preview())
        .environment(\.layoutDirection, .rightToLeft)
}
