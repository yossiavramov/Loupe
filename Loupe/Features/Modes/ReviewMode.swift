import Foundation

/// The ways to review the library, listed on the Modes home screen.
/// Plain data, so `nonisolated` (the target defaults to the main actor).
nonisolated enum ReviewMode: String, CaseIterable, Identifiable, Hashable {
    case sideBySide
    case clusters
    case bursts
    case videosBySize
    case screenshots
    case markedForDeletion

    var id: Self { self }

    var title: LocalizedStringResource {
        switch self {
        case .sideBySide: "Side by Side"
        case .clusters: "Clusters"
        case .bursts: "Bursts"
        case .videosBySize: "Videos by Size"
        case .screenshots: "Screenshots"
        case .markedForDeletion: "Marked for Deletion"
        }
    }

    var summary: LocalizedStringResource {
        switch self {
        case .sideBySide: "Compare 2 or 3 photos and keep the best."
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
        case .sideBySide: "rectangle.split.3x1"
        case .clusters: "square.grid.3x3.square"
        case .bursts: "square.stack.3d.down.forward"
        case .videosBySize: "video"
        case .screenshots: "camera.viewfinder"
        case .markedForDeletion: "trash"
        }
    }

    /// The stage of the plan that builds this mode. Used by the placeholder screen.
    var plannedStage: Int {
        switch self {
        case .sideBySide: 2
        case .markedForDeletion: 4
        case .clusters: 6
        case .bursts, .videosBySize, .screenshots: 7
        }
    }
}
