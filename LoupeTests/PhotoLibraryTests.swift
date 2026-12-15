import Testing
@testable import Loupe

struct LibraryChangeSummaryTests {
    @Test func addingOrRemovingMatters() {
        #expect(LibraryChangeSummary(inserted: 1, removed: 0, isFullReload: false).addsOrRemovesMedia)
        #expect(LibraryChangeSummary(inserted: 0, removed: 3, isFullReload: false).addsOrRemovesMedia)
    }

    @Test func editsAloneDoNotMatter() {
        #expect(!LibraryChangeSummary(inserted: 0, removed: 0, isFullReload: false).addsOrRemovesMedia)
    }

    @Test func aFullReloadMatters() {
        #expect(LibraryChangeSummary(inserted: 0, removed: 0, isFullReload: true).addsOrRemovesMedia)
    }
}

struct MediaAvailabilityTests {
    let queue = ["a", "b", "c", "d"]

    @Test func keepsTheCurrentItemWhenItIsAvailable() {
        #expect(MediaAvailability.firstAvailableIndex(in: queue, startingAt: 1) { _ in true } == 1)
    }

    @Test func skipsItemsThatAreGone() {
        let gone: Set = ["b", "c"]
        #expect(MediaAvailability.firstAvailableIndex(in: queue, startingAt: 1) { !gone.contains($0) } == 3)
    }

    @Test func returnsNilWhenNothingIsLeft() {
        #expect(MediaAvailability.firstAvailableIndex(in: queue, startingAt: 2) { $0 == "a" } == nil)
        #expect(MediaAvailability.firstAvailableIndex(in: queue, startingAt: 4) { _ in true } == nil)
        #expect(MediaAvailability.firstAvailableIndex(in: [String](), startingAt: 0) { _ in true } == nil)
    }
}

/// A library the test changes by hand.
nonisolated final class FakeLibrary: PhotoLibraryReading, @unchecked Sendable {
    var snapshot: LibrarySnapshot
    private let stream: AsyncStream<Void>
    private let continuation: AsyncStream<Void>.Continuation

    init(snapshot: LibrarySnapshot) {
        self.snapshot = snapshot
        (stream, continuation) = AsyncStream.makeStream()
    }

    func loadSnapshot() async -> LibrarySnapshot { snapshot }
    func changes() -> AsyncStream<Void> { stream }

    /// Changes the library and reports it, like Photos would.
    func change(to newSnapshot: LibrarySnapshot) {
        snapshot = newSnapshot
        continuation.yield()
    }
}

@MainActor
struct LibraryModelTests {
    let before = LibrarySnapshot(photoCount: 10, videoCount: 2)
    let after = LibrarySnapshot(photoCount: 9, videoCount: 2)

    /// Waits for the model to catch up with work on other tasks.
    func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<1000 where !condition() { await Task.yield() }
    }

    @Test func aChangeShowsTheBubbleButKeepsTheSnapshot() async {
        let library = FakeLibrary(snapshot: before)
        let model = LibraryModel(library: library)
        let task = Task { await model.run() }
        defer { task.cancel() }

        await waitUntil { model.snapshot != nil }
        #expect(model.snapshot == before)
        #expect(!model.hasPendingUpdate)

        library.change(to: after)
        await waitUntil { model.hasPendingUpdate }
        #expect(model.hasPendingUpdate)
        #expect(model.snapshot == before)
    }

    @Test func applyingTheUpdateReloadsAndHidesTheBubble() async {
        let library = FakeLibrary(snapshot: before)
        let model = LibraryModel(library: library)
        let task = Task { await model.run() }
        defer { task.cancel() }

        await waitUntil { model.snapshot != nil }
        library.change(to: after)
        await waitUntil { model.hasPendingUpdate }

        await model.applyUpdate()
        #expect(model.snapshot == after)
        #expect(!model.hasPendingUpdate)
    }
}
