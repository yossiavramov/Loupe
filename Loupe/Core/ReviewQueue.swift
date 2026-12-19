import Foundation
import Photos

/// Which photos a review goes through.
nonisolated enum ReviewScope: String, Sendable, CaseIterable {
    /// Only photos with no decision yet: the normal review.
    case unreviewed
    /// Every photo not marked for deletion, including ones already kept or
    /// seen: reviewing again from the beginning.
    case notMarkedForDeletion

    /// Whether a photo with this decision (nil: none) belongs in the review.
    func includes(_ decision: Decision?) -> Bool {
        switch self {
        case .unreviewed: decision == nil
        case .notMarkedForDeletion: decision != .delete
        }
    }
}

/// The photos one review mode goes through, in library order, and how far
/// it got.
///
/// Built once from a library snapshot and kept until the person taps
/// "Library Updated", so changes never reshuffle a review in progress.
/// Photos deleted in the meantime are skipped when a set is taken.
nonisolated struct ReviewQueue: Sendable, Equatable {
    /// Local identifiers of the photos to review, in order.
    let items: [String]
    /// The index of the next photo to show.
    private(set) var position: Int

    /// - Parameters:
    ///   - libraryOrder: every photo in the library, in review order.
    ///   - decisions: the saved decisions; photos left out have none.
    ///   - scope: which photos to include.
    ///   - resumeAt: the first photo of the set that was showing when the
    ///     review stopped. The queue starts there. When it's gone (deleted,
    ///     or now decided and left out) the queue starts at the beginning.
    init(libraryOrder: [String], decisions: [String: Decision], scope: ReviewScope, resumeAt: String? = nil) {
        let included = libraryOrder.filter { scope.includes(decisions[$0]) }
        self.items = included
        self.position = resumeAt.flatMap { included.firstIndex(of: $0) } ?? 0
    }

    /// True when every photo has been shown.
    var isFinished: Bool { position >= items.count }

    /// How many photos haven't been shown yet (some may turn out deleted).
    var remainingCount: Int { max(items.count - position, 0) }

    /// Takes the next `size` photos that still exist and moves past them.
    ///
    /// Returns fewer than `size` near the end, and an empty set when none
    /// is left.
    /// - Parameter existing: the identifiers among the given ones that still
    ///   exist (`MediaAvailability.existing(among:)`).
    mutating func takeSet(size: Int, existing: ([String]) -> Set<String>) -> [String] {
        guard size > 0 else { return [] }
        var set: [String] = []
        // Checks a few more than needed at a time, so a deleted photo or two
        // doesn't cost another lookup.
        let batch = size * 2
        while set.count < size, position < items.count {
            let candidates = Array(items[position..<min(position + batch, items.count)])
            let found = existing(candidates)
            for candidate in candidates {
                position += 1
                if found.contains(candidate) {
                    set.append(candidate)
                    if set.count == size { break }
                }
            }
        }
        return set
    }
}

/// Lists the library's photos in review order.
///
/// A protocol so tests can use a fake library.
nonisolated protocol PhotoOrderReading: Sendable {
    /// Local identifiers of every photo (no videos), oldest first.
    func photoIdentifiers() async -> [String]
}

/// The real library, sorted by the date each photo was taken.
nonisolated struct SystemPhotoOrder: PhotoOrderReading {
    @concurrent func photoIdentifiers() async -> [String] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        let result = PHAsset.fetchAssets(with: .image, options: options)
        var identifiers: [String] = []
        identifiers.reserveCapacity(result.count)
        result.enumerateObjects { asset, _, _ in identifiers.append(asset.localIdentifier) }
        return identifiers
    }
}

/// Builds a mode's queue from the library and the saved data.
nonisolated struct ReviewQueueLoader: Sendable {
    let library: any PhotoOrderReading
    let store: ReviewStore

    /// The queue for `mode`, continuing where it stopped.
    func load(mode: String, scope: ReviewScope = .unreviewed) async throws -> ReviewQueue {
        async let order = library.photoIdentifiers()
        let decisions = try await store.allDecisions()
        let resumeAt = try await store.currentItem(forMode: mode)
        return ReviewQueue(libraryOrder: await order, decisions: decisions, scope: scope, resumeAt: resumeAt)
    }
}
