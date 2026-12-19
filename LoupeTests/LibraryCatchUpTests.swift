import Foundation
import Testing
@testable import Loupe

/// A change history the test controls. Bookmarks are numbers.
nonisolated final class FakeHistory: LibraryHistoryReading, @unchecked Sendable {
    var now = 1
    /// The changes reported for each bookmark.
    var changesSince: [Int: LibraryChanges] = [:]
    var existingItems: Set<String> = []

    func currentBookmark() -> Data? { Data(String(now).utf8) }

    func changes(since bookmark: Data) -> LibraryChanges {
        let number = Int(String(decoding: bookmark, as: UTF8.self)) ?? -1
        return changesSince[number] ?? .none
    }

    func existing(among identifiers: [String]) -> Set<String> {
        existingItems.intersection(identifiers)
    }
}

struct LibraryCatchUpTests {
    let store: ReviewStore
    let history = FakeHistory()
    let catchUp: LibraryCatchUp

    init() throws {
        store = ReviewStore(modelContainer: try ReviewStore.makeContainer(inMemory: true))
        catchUp = LibraryCatchUp(history: history, store: store)
    }

    @Test func theFirstRunOnlySavesABookmark() async throws {
        try await store.setDecision(.keep, for: "a")
        let changes = try await catchUp.run()
        #expect(changes == .none)
        #expect(try await store.libraryBookmark() == Data("1".utf8))
        #expect(try await store.decision(for: "a") == .keep)
    }

    @Test func removesDecisionsOfDeletedItems() async throws {
        try await catchUp.run()
        try await store.setDecision(.delete, for: "gone")
        try await store.setDecision(.keep, for: "here")
        history.changesSince[1] = LibraryChanges(inserted: ["new"], deleted: ["gone"])
        history.now = 2

        let changes = try await catchUp.run()
        #expect(changes.inserted == ["new"])
        #expect(try await store.decision(for: "gone") == nil)
        #expect(try await store.decision(for: "here") == .keep)
        #expect(try await store.libraryBookmark() == Data("2".utf8))
    }

    @Test func expiredHistoryChecksEverySavedItem() async throws {
        try await catchUp.run()
        try await store.setDecision(.delete, for: "gone")
        try await store.setDecision(.keep, for: "here")
        history.changesSince[1] = LibraryChanges(historyExpired: true)
        history.existingItems = ["here"]

        let changes = try await catchUp.run()
        #expect(changes.deleted == ["gone"])
        #expect(try await store.decision(for: "gone") == nil)
        #expect(try await store.decision(for: "here") == .keep)
    }

    @Test func theBookmarkSurvivesInTheStore() async throws {
        try await store.saveLibraryBookmark(Data("7".utf8))
        try await store.saveLibraryBookmark(Data("8".utf8))
        #expect(try await store.libraryBookmark() == Data("8".utf8))
    }
}
