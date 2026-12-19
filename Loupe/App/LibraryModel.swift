import Observation

/// The library as the app's screens see it.
///
/// Changes don't update the screens by themselves. They set
/// `hasPendingUpdate`, which shows the "Library Updated" bubble; the
/// snapshot is reloaded only when the person taps it, or at the next launch.
@Observable
final class LibraryModel {
    /// The library as of the last load. Nil until the first load finishes.
    private(set) var snapshot: LibrarySnapshot?
    /// True when media was added or removed since `snapshot` was loaded.
    private(set) var hasPendingUpdate = false
    /// Goes up by one after every load, so screens know to rebuild what
    /// they built from the library.
    private(set) var loadCount = 0

    private let library: any PhotoLibraryReading
    private let catchUp: LibraryCatchUp?

    /// - Parameter catchUp: brings saved data up to date with the library
    ///   on every load; nil skips it (previews).
    init(library: any PhotoLibraryReading = SystemPhotoLibrary(), catchUp: LibraryCatchUp? = nil) {
        self.library = library
        self.catchUp = catchUp
    }

    /// Loads the library, then watches it until the calling task is
    /// cancelled. Call it from `.task` once Loupe can read the library.
    func run() async {
        let changes = library.changes()
        await reload()
        for await _ in changes {
            hasPendingUpdate = true
        }
    }

    /// Picks up the changes behind the bubble.
    func applyUpdate() async {
        await reload()
    }

    private func reload() async {
        hasPendingUpdate = false
        do {
            try await catchUp?.run()
        } catch {
            // Saved data stays as it was; the next load tries again.
            print("Library catch-up failed: \(error)")
        }
        snapshot = await library.loadSnapshot()
        loadCount += 1
    }
}

#if DEBUG
/// A library that never changes, for previews.
nonisolated struct FixedPhotoLibrary: PhotoLibraryReading {
    let snapshot: LibrarySnapshot

    func loadSnapshot() async -> LibrarySnapshot { snapshot }
    func changes() -> AsyncStream<Void> { AsyncStream { _ in } }
}

extension LibraryModel {
    static func preview() -> LibraryModel {
        LibraryModel(library: FixedPhotoLibrary(snapshot: LibrarySnapshot(photoCount: 28_412, videoCount: 1_530)))
    }
}
#endif
