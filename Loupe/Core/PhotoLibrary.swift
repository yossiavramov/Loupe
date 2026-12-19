import Photos
import Synchronization

/// What Loupe knows about the library at one moment.
///
/// Screens work from a snapshot and keep it until the person taps
/// "Library Updated", so a change never reshuffles a review in progress.
nonisolated struct LibrarySnapshot: Sendable, Equatable {
    var photoCount: Int
    var videoCount: Int
}

/// Reads the photo library and reports changes.
///
/// A protocol so tests can use a fake library.
nonisolated protocol PhotoLibraryReading: Sendable {
    /// Reads the library as it is now.
    func loadSnapshot() async -> LibrarySnapshot
    /// Yields once for every change that adds or removes media.
    /// Ends when the caller stops iterating (for example, a cancelled task).
    func changes() -> AsyncStream<Void>
}

/// The real `PHPhotoLibrary`.
nonisolated struct SystemPhotoLibrary: PhotoLibraryReading {
    @concurrent func loadSnapshot() async -> LibrarySnapshot {
        LibrarySnapshot(
            photoCount: PHAsset.fetchAssets(with: .image, options: nil).count,
            videoCount: PHAsset.fetchAssets(with: .video, options: nil).count
        )
    }

    func changes() -> AsyncStream<Void> {
        AsyncStream { continuation in
            let observer = LibraryChangeObserver { continuation.yield() }
            PHPhotoLibrary.shared().register(observer)
            continuation.onTermination = { _ in
                PHPhotoLibrary.shared().unregisterChangeObserver(observer)
            }
        }
    }
}

/// Which changes matter to Loupe: media added or removed. Edits, favorites
/// and iCloud download progress don't, so they don't show the bubble.
nonisolated struct LibraryChangeSummary: Sendable, Equatable {
    var inserted: Int
    var removed: Int
    /// Photos couldn't describe the change item by item, so anything may
    /// have changed.
    var isFullReload: Bool

    var addsOrRemovesMedia: Bool {
        isFullReload || inserted > 0 || removed > 0
    }
}

extension LibraryChangeSummary {
    nonisolated init(_ details: PHFetchResultChangeDetails<PHAsset>) {
        self.init(
            inserted: details.insertedIndexes?.count ?? 0,
            removed: details.removedIndexes?.count ?? 0,
            isFullReload: !details.hasIncrementalChanges
        )
    }
}

/// Watches every asset in the library and calls `onChange` when media is
/// added or removed. Photos calls it on a background queue.
private nonisolated final class LibraryChangeObserver: NSObject, PHPhotoLibraryChangeObserver, Sendable {
    private let watched: Mutex<PHFetchResult<PHAsset>>
    private let onChange: @Sendable () -> Void

    init(onChange: @escaping @Sendable () -> Void) {
        self.watched = Mutex(PHAsset.fetchAssets(with: nil))
        self.onChange = onChange
    }

    func photoLibraryDidChange(_ change: PHChange) {
        let matters = watched.withLock { result -> Bool in
            guard let details = change.changeDetails(for: result) else { return false }
            result = details.fetchResultAfterChanges
            return LibraryChangeSummary(details).addsOrRemovesMedia
        }
        if matters { onChange() }
    }
}

/// Checks whether media still exists, so a review can skip items that were
/// deleted elsewhere (another app, another device through iCloud) or that
/// are no longer shared with Loupe.
nonisolated enum MediaAvailability {
    /// The identifiers among `identifiers` that still exist and that Loupe
    /// can read.
    static func existing(among identifiers: [String]) -> Set<String> {
        let result = PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: nil)
        var found = Set<String>()
        result.enumerateObjects { asset, _, _ in found.insert(asset.localIdentifier) }
        return found
    }

    /// The first index at or after `start` whose item is available, or nil
    /// when none is left.
    static func firstAvailableIndex<Item>(
        in items: [Item],
        startingAt start: Int,
        isAvailable: (Item) -> Bool
    ) -> Int? {
        guard start < items.count else { return nil }
        return items[max(start, 0)...].firstIndex(where: isAvailable)
    }
}

/// Looks up the identifiers that match the same items on other devices
/// that share the iCloud Photos library.
nonisolated enum CloudIdentifiers {
    /// The cloud identifier for each local identifier. Items without one
    /// (not in iCloud yet, or unknown) are left out.
    static func lookUp(_ localIdentifiers: [String]) -> [String: String] {
        let mappings = PHPhotoLibrary.shared().cloudIdentifierMappings(forLocalIdentifiers: localIdentifiers)
        var result: [String: String] = [:]
        for (localIdentifier, mapping) in mappings {
            if case .success(let cloudIdentifier) = mapping {
                result[localIdentifier] = cloudIdentifier.archivalStringValue
            }
        }
        return result
    }
}
