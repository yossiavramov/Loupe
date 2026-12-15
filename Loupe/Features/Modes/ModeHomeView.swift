import SwiftUI
import UIKit

/// The home screen: shows the selected review mode.
///
/// The mode switcher lives in the leading side of the navigation bar:
/// - Compact width (iPhone, narrow iPad Split View): a mode button that opens
///   the mode list, plus a Filters button when the mode has filters.
/// - Regular width (iPad): a segmented control with the featured modes and a
///   "More" segment that opens the same mode list.
///
/// The chosen mode is saved and becomes the default next time.
struct ModeHomeView: View {
    @AppStorage("selectedReviewMode") private var mode: ReviewMode = .deviceDefault
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @State private var isShowingModePicker = false
    @State private var hasPhotoAccess = PhotoLibraryAccess.canRead

    var body: some View {
        ModePlaceholderView(mode: mode, hasPhotoAccess: hasPhotoAccess)
            .navigationTitle(Text(mode.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    if horizontalSizeClass == .compact {
                        modeButton
                    } else {
                        segmentedControl
                    }
                    if mode.hasFilters {
                        Button("Filters", systemImage: "line.3.horizontal.decrease") {}
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink(value: Route.settings) {
                        Label("Settings", systemImage: "gearshape")
                    }
                }
            }
            .onChange(of: scenePhase) {
                // Picks up the answer to the permission prompt, or a change in Settings.
                if scenePhase == .active { hasPhotoAccess = PhotoLibraryAccess.canRead }
            }
    }

    private var modeButton: some View {
        Button {
            isShowingModePicker = true
        } label: {
            Label("Modes", systemImage: mode.systemImage)
        }
        .popover(isPresented: $isShowingModePicker) { modePicker }
    }

    private var segmentedControl: some View {
        ModeSegmentedControl(
            modes: ReviewMode.featured,
            selection: mode,
            onSelect: { mode = $0 },
            onMore: { isShowingModePicker = true }
        )
        .popover(isPresented: $isShowingModePicker) { modePicker }
    }

    private var modePicker: some View {
        ModePickerView(selection: mode) { newMode in
            mode = newMode
            isShowingModePicker = false
        }
        .presentationCompactAdaptation(.popover)
    }
}

extension ReviewMode {
    /// The first-launch mode: Side by Side on iPad, Swipe on iPhone.
    @MainActor static var deviceDefault: ReviewMode {
        UIDevice.current.userInterfaceIdiom == .pad ? .sideBySide : .swipe
    }
}

#Preview {
    NavigationStack { ModeHomeView() }
}

#Preview("Right to left") {
    NavigationStack { ModeHomeView() }
        .environment(\.layoutDirection, .rightToLeft)
}
