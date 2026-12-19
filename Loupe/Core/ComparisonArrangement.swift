import Foundation

/// How a comparison mode lays out its photos.
nonisolated enum ComparisonArrangement: Sendable, Equatable {
    /// Next to each other.
    case columns
    /// Stacked, one under the other.
    case rows
    /// Two by two.
    case grid

    /// The arrangement for a set of photos. Four photos use the grid.
    /// Two or three use rows when every one is landscape (wider than tall),
    /// and columns otherwise (all portrait, square, or a mix).
    static func `for`(_ set: [MediaInfo], size: Int) -> ComparisonArrangement {
        if size == 4 { return .grid }
        let allLandscape = !set.isEmpty && set.allSatisfy { $0.orientation == .landscape }
        return allLandscape ? .rows : .columns
    }
}
