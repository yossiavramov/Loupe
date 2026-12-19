import Foundation
import Photos

/// The order a review goes through the photos, by the date they were taken.
nonisolated enum ReviewOrder: String, Sendable, CaseIterable {
    case oldestFirst
    case newestFirst
}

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
    let order: ReviewOrder
    let scope: ReviewScope
    /// The index of the next photo to show.
    private(set) var position: Int

    /// - Parameters:
    ///   - libraryOrder: every photo in the library, oldest first.
    ///   - order: the order to review them in.
    ///   - decisions: the saved decisions; photos left out have none.
    ///   - scope: which photos to include.
    ///   - resumeAt: the first photo of the set that was showing when the
    ///     review stopped. The queue starts there. When it's gone (deleted,
    ///     or now decided and left out) the queue starts at the beginning.
    init(
        libraryOrder: [String],
        order: ReviewOrder = .oldestFirst,
        decisions: [String: Decision],
        scope: ReviewScope,
        resumeAt: String? = nil
    ) {
        var included = libraryOrder.filter { scope.includes(decisions[$0]) }
        if order == .newestFirst { included.reverse() }
        self.items = included
        self.order = order
        self.scope = scope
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

    /// The queue for `mode`, continuing where it stopped, with the order
    /// and scope it was using.
    func load(mode: String) async throws -> ReviewQueue {
        async let photos = library.photoIdentifiers()
        let decisions = try await store.allDecisions()
        let progress = try await store.progress(forMode: mode)
        return ReviewQueue(
            libraryOrder: await photos,
            order: progress.order,
            decisions: decisions,
            scope: progress.scope,
            resumeAt: progress.currentItem
        )
    }

    /// Saves the decisions for the set that was showing and where the
    /// review continues.
    /// - Parameter resumeAt: the first photo of the next set, or nil when
    ///   the review reached the end. Reaching the end goes back to the
    ///   normal review, so reopening the mode shows only new photos.
    func save(_ decisions: [String: Decision], mode: String, resumeAt: String?) async throws {
        let cloudIdentifiers = CloudIdentifiers.lookUp(Array(decisions.keys))
        for (item, decision) in decisions {
            try await store.setDecision(decision, for: item, cloudIdentifier: cloudIdentifiers[item])
        }
        if let resumeAt {
            try await store.saveProgress(mode: mode, currentItem: resumeAt)
        } else {
            let progress = try await store.progress(forMode: mode)
            try await store.startReview(mode: mode, order: progress.order, scope: .unreviewed)
        }
    }

    /// Starts `mode` over from its first photo, in the same order, with
    /// every photo not marked for deletion. Used at the end of the library.
    func reviewAgain(_ mode: String) async throws -> ReviewQueue {
        let progress = try await store.progress(forMode: mode)
        try await store.startReview(mode: mode, order: progress.order, scope: .notMarkedForDeletion)
        return try await load(mode: mode)
    }

    /// Whether reviewing again would show anything: at least one photo
    /// isn't marked for deletion.
    func canReviewAgain() async throws -> Bool {
        async let photos = library.photoIdentifiers()
        let decisions = try await store.allDecisions()
        return await photos.contains { decisions[$0] != .delete }
    }

    /// Switches `mode` to `order`. That starts a new review from the first
    /// photo of every photo not marked for deletion.
    func changeOrder(of mode: String, to order: ReviewOrder) async throws -> ReviewQueue {
        try await store.startReview(mode: mode, order: order, scope: .notMarkedForDeletion)
        return try await load(mode: mode)
    }
}
