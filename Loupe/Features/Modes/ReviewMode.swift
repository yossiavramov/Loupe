import Foundation

/// The ways to review the library. The selected mode is the app's home screen.
/// Plain data, so `nonisolated` (the target defaults to the main actor).
nonisolated enum ReviewMode: String, CaseIterable, Identifiable, Hashable {
    case compareTwo
    case compareThree
    case compareFour
    case swipe
    case clusters
    case bursts
    case videosBySize
    case screenshots
    case markedForDeletion

    var id: Self { self }

    /// The modes shown as segments in the iPad navigation bar. The rest are
    /// under "More".
    static let featured: [ReviewMode] = [.compareTwo, .compareThree, .compareFour]

    var title: LocalizedStringResource {
        switch self {
        case .compareTwo: "Compare 2"
        case .compareThree: "Compare 3"
        case .compareFour: "Compare 4"
        case .swipe: "Swipe"
        case .clusters: "Clusters"
        case .bursts: "Bursts"
        case .videosBySize: "Videos by Size"
        case .screenshots: "Screenshots"
        case .markedForDeletion: "Marked for Deletion"
        }
    }

    var summary: LocalizedStringResource {
        switch self {
        case .compareTwo: "See 2 photos side by side and keep the best."
        case .compareThree: "See 3 photos side by side and keep the best."
        case .compareFour: "See 4 photos in a grid and keep the best."
        case .swipe: "Go through photos one at a time with a swipe."
        case .clusters: "Review groups of similar photos together."
        case .bursts: "Pick the keepers from each burst."
        case .videosBySize: "Start with the videos that take the most space."
        case .screenshots: "Go through your screenshots quickly."
        case .markedForDeletion: "Check everything you marked, then delete it."
        }
    }

    /// An SF Symbol name.
    var systemImage: String {
        switch self {
        case .compareTwo: "rectangle.split.2x1"
        case .compareThree: "rectangle.split.3x1"
        case .compareFour: "rectangle.split.2x2"
        case .swipe: "rectangle.stack"
        case .clusters: "square.grid.3x3.square"
        case .bursts: "square.stack.3d.down.forward"
        case .videosBySize: "video"
        case .screenshots: "camera.viewfinder"
        case .markedForDeletion: "trash"
        }
    }

    /// Whether this mode has filters. Shows the Filters button in the
    /// navigation bar. No mode has filters yet.
    var hasFilters: Bool { false }

    /// The stage of the plan that builds this mode, or nil if it isn't
    /// scheduled yet. Used by the placeholder screen.
    var plannedStage: Int? {
        switch self {
        case .compareTwo, .compareThree, .compareFour: 2
        case .swipe: nil
        case .markedForDeletion: 4
        case .clusters: 6
        case .bursts, .videosBySize, .screenshots: 7
        }
    }
}
