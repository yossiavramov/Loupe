import Foundation
import Photos

/// What changed in the library between two moments.
nonisolated struct LibraryChanges: Sendable, Equatable {
    var inserted: Set<String> = []
    var updated: Set<String> = []
    var deleted: Set<String> = []
    /// True when Photos no longer has the history back to the bookmark
    /// (it keeps a limited amount), so anything may have changed and the
    /// sets above are incomplete.
    var historyExpired = false

    static let none = LibraryChanges()
}

/// Reads the library's change history, as recorded by Photos even while
/// Loupe isn't running.
///
/// A bookmark is an opaque `Data` value. A protocol so tests can use a fake.
nonisolated protocol LibraryHistoryReading: Sendable {
    /// A bookmark for the library as it is now.
    func currentBookmark() -> Data?
    /// What changed since `bookmark` was taken.
    func changes(since bookmark: Data) -> LibraryChanges
    /// The identifiers among `identifiers` that still exist.
    func existing(among identifiers: [String]) -> Set<String>
}

/// The real Photos change history (`PHPersistentChangeToken`).
nonisolated struct SystemLibraryHistory: LibraryHistoryReading {
    func currentBookmark() -> Data? {
        try? NSKeyedArchiver.archivedData(
            withRootObject: PHPhotoLibrary.shared().currentChangeToken,
            requiringSecureCoding: true
        )
    }

    func existing(among identifiers: [String]) -> Set<String> {
        MediaAvailability.existing(among: identifiers)
    }

    func changes(since bookmark: Data) -> LibraryChanges {
        guard let token = try? NSKeyedUnarchiver.unarchivedObject(
            ofClass: PHPersistentChangeToken.self, from: bookmark
        ) else {
            return LibraryChanges(historyExpired: true)
        }
        do {
            var result = LibraryChanges()
            for change in try PHPhotoLibrary.shared().fetchPersistentChanges(since: token) {
                let details = try change.changeDetails(for: .asset)
                result.inserted.formUnion(details.insertedLocalIdentifiers)
                result.updated.formUnion(details.updatedLocalIdentifiers)
                result.deleted.formUnion(details.deletedLocalIdentifiers)
            }
            // An item added and then deleted in the same span is simply gone.
            result.inserted.subtract(result.deleted)
            result.updated.subtract(result.deleted)
            return result
        } catch {
            // Expired history, or any other failure: treat everything as
            // possibly changed rather than miss something.
            return LibraryChanges(historyExpired: true)
        }
    }
}

/// Brings Loupe's saved data up to date with the library: removes the
/// decisions of items that were deleted, then moves the bookmark to now.
///
/// Runs at launch and when the person taps "Library Updated". Stage 6 will
/// also use the changes to recompute only the clusters they touch.
nonisolated struct LibraryCatchUp: Sendable {
    let history: any LibraryHistoryReading
    let store: ReviewStore

    /// Returns what changed since the last catch-up (nothing on first run).
    @discardableResult
    func run() async throws -> LibraryChanges {
        let now = history.currentBookmark()
        var changes = LibraryChanges.none
        if let saved = try await store.libraryBookmark() {
            changes = history.changes(since: saved)
        }
        if changes.historyExpired {
            // The deleted list is incomplete, so check every saved item.
            let saved = try await store.allDecidedItems()
            let existing = history.existing(among: saved)
            changes.deleted = Set(saved).subtracting(existing)
        }
        try await store.clearDecisions(for: changes.deleted)
        if let now { try await store.saveLibraryBookmark(now) }
        return changes
    }
}
