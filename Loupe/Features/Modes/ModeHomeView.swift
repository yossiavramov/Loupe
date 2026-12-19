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
    @State private var isShowingModePicker = false

    var body: some View {
        Group {
            if let size = mode.comparisonSize {
                ComparisonView(mode: mode, size: size)
            } else {
                ModePlaceholderView(mode: mode)
            }
        }
        .libraryUpdatedBubble()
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
        .environment(PhotoAccessModel.preview(.full))
        .environment(LibraryModel.preview())
}

#Preview("Right to left") {
    NavigationStack { ModeHomeView() }
        .environment(PhotoAccessModel.preview(.full))
        .environment(LibraryModel.preview())
        .environment(\.layoutDirection, .rightToLeft)
}
