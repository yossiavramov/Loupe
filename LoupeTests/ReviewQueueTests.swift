import Foundation
import Testing
@testable import Loupe

/// A library with photos in a fixed order.
nonisolated struct FakePhotoOrder: PhotoOrderReading {
    let identifiers: [String]
    func photoIdentifiers() async -> [String] { identifiers }
}

struct ReviewQueueTests {
    let library = ["a", "b", "c", "d", "e", "f"]
    /// Every photo still exists.
    let allExist: ([String]) -> Set<String> = { Set($0) }

    @Test func aNewReviewShowsEveryPhotoInOrder() {
        var queue = ReviewQueue(libraryOrder: library, decisions: [:], scope: .unreviewed)
        #expect(queue.takeSet(size: 2, existing: allExist) == ["a", "b"])
        #expect(queue.takeSet(size: 2, existing: allExist) == ["c", "d"])
        #expect(queue.remainingCount == 2)
    }

    @Test func theNormalReviewSkipsEveryDecision() {
        let decisions: [String: Decision] = ["a": .keep, "b": .delete, "c": .seen]
        let queue = ReviewQueue(libraryOrder: library, decisions: decisions, scope: .unreviewed)
        #expect(queue.items == ["d", "e", "f"])
    }

    @Test func reviewingAgainSkipsOnlyPhotosMarkedForDeletion() {
        let decisions: [String: Decision] = ["a": .keep, "b": .delete, "c": .seen]
        let queue = ReviewQueue(libraryOrder: library, decisions: decisions, scope: .notMarkedForDeletion)
        #expect(queue.items == ["a", "c", "d", "e", "f"])
    }

    @Test func continuesFromTheSetThatWasShowing() {
        var queue = ReviewQueue(libraryOrder: library, decisions: [:], scope: .notMarkedForDeletion, resumeAt: "c")
        #expect(queue.takeSet(size: 3, existing: allExist) == ["c", "d", "e"])
    }

    @Test func startsOverWhenTheSavedPhotoIsGone() {
        var queue = ReviewQueue(libraryOrder: library, decisions: [:], scope: .unreviewed, resumeAt: "deleted")
        #expect(queue.takeSet(size: 2, existing: allExist) == ["a", "b"])
    }

    @Test func skipsPhotosDeletedSinceTheQueueWasBuilt() {
        var queue = ReviewQueue(libraryOrder: library, decisions: [:], scope: .unreviewed)
        let stillThere: ([String]) -> Set<String> = { Set($0).subtracting(["b", "c", "d"]) }
        #expect(queue.takeSet(size: 2, existing: stillThere) == ["a", "e"])
        #expect(queue.takeSet(size: 2, existing: stillThere) == ["f"])
        #expect(queue.isFinished)
    }

    @Test func theLastSetCanBeSmaller() {
        var queue = ReviewQueue(libraryOrder: library, decisions: [:], scope: .unreviewed)
        #expect(queue.takeSet(size: 4, existing: allExist).count == 4)
        #expect(queue.takeSet(size: 4, existing: allExist) == ["e", "f"])
        #expect(queue.takeSet(size: 4, existing: allExist).isEmpty)
        #expect(queue.isFinished)
    }

    @Test func anEmptyLibraryIsFinishedRightAway() {
        var queue = ReviewQueue(libraryOrder: [], decisions: [:], scope: .unreviewed)
        #expect(queue.isFinished)
        #expect(queue.takeSet(size: 2, existing: allExist).isEmpty)
    }

    @Test func newestFirstReversesTheOrder() {
        let queue = ReviewQueue(libraryOrder: library, order: .newestFirst, decisions: ["f": .keep], scope: .unreviewed)
        #expect(queue.items == ["e", "d", "c", "b", "a"])
    }

    @Test func theLoaderUsesSavedDecisionsAndProgress() async throws {
        let store = ReviewStore(modelContainer: try ReviewStore.makeContainer(inMemory: true))
        try await store.setDecision(.keep, for: "a")
        try await store.setDecision(.delete, for: "b")
        try await store.saveProgress(mode: "trio", currentItem: "d")
        let loader = ReviewQueueLoader(library: FakePhotoOrder(identifiers: library), store: store)

        var trio = try await loader.load(mode: "trio")
        #expect(trio.items == ["c", "d", "e", "f"])
        #expect(trio.takeSet(size: 3, existing: allExist) == ["d", "e", "f"])
    }

    @Test func changingTheOrderReviewsEverythingNotMarkedForDeletion() async throws {
        let store = ReviewStore(modelContainer: try ReviewStore.makeContainer(inMemory: true))
        try await store.setDecision(.keep, for: "a")
        try await store.setDecision(.delete, for: "b")
        try await store.saveProgress(mode: "quad", currentItem: "e")
        let loader = ReviewQueueLoader(library: FakePhotoOrder(identifiers: library), store: store)

        let quad = try await loader.changeOrder(of: "quad", to: .newestFirst)
        #expect(quad.items == ["f", "e", "d", "c", "a"])
        #expect(quad.position == 0)

        // Reopening continues the new review where it stopped.
        try await store.saveProgress(mode: "quad", currentItem: "c")
        let reopened = try await loader.load(mode: "quad")
        #expect(reopened.items == ["f", "e", "d", "c", "a"])
        #expect(reopened.position == 3)
        // Other modes keep their own review.
        #expect(try await loader.load(mode: "trio").items == ["c", "d", "e", "f"])
    }
}

struct ReviewQueueSavingTests {
    let library = ["a", "b", "c", "d"]

    @Test func savingASetRecordsDecisionsAndWhereToContinue() async throws {
        let store = ReviewStore(modelContainer: try ReviewStore.makeContainer(inMemory: true))
        let loader = ReviewQueueLoader(library: FakePhotoOrder(identifiers: library), store: store)
        try await loader.save(["a": .keep, "b": .delete], mode: "sideBySide", resumeAt: "c")
        #expect(try await store.decision(for: "a") == .keep)
        #expect(try await store.decision(for: "b") == .delete)
        let queue = try await loader.load(mode: "sideBySide")
        #expect(queue.items == ["c", "d"])
        #expect(queue.position == 0)
    }

    @Test func reachingTheEndOfAReviewAgainReturnsToTheNormalReview() async throws {
        let store = ReviewStore(modelContainer: try ReviewStore.makeContainer(inMemory: true))
        let loader = ReviewQueueLoader(library: FakePhotoOrder(identifiers: library), store: store)
        _ = try await loader.changeOrder(of: "trio", to: .newestFirst)
        try await loader.save(["a": .keep, "b": .keep, "c": .keep, "d": .keep], mode: "trio", resumeAt: nil)
        let queue = try await loader.load(mode: "trio")
        #expect(queue.scope == .unreviewed)
        #expect(queue.order == .newestFirst)
        #expect(queue.isFinished)
    }
}

struct ReviewAgainTests {
    let library = ["a", "b", "c"]

    @Test func reviewingAgainShowsEverythingNotMarkedForDeletionInTheSameOrder() async throws {
        let store = ReviewStore(modelContainer: try ReviewStore.makeContainer(inMemory: true))
        let loader = ReviewQueueLoader(library: FakePhotoOrder(identifiers: library), store: store)
        try await store.startReview(mode: "quad", order: .newestFirst, scope: .unreviewed)
        try await loader.save(["a": .keep, "b": .delete, "c": .seen], mode: "quad", resumeAt: nil)
        #expect(try await loader.load(mode: "quad").isFinished)
        #expect(try await loader.canReviewAgain())

        let again = try await loader.reviewAgain("quad")
        #expect(again.items == ["c", "a"])
        #expect(again.order == .newestFirst)
    }

    @Test func nothingToReviewAgainWhenEverythingIsMarkedForDeletion() async throws {
        let store = ReviewStore(modelContainer: try ReviewStore.makeContainer(inMemory: true))
        let loader = ReviewQueueLoader(library: FakePhotoOrder(identifiers: library), store: store)
        try await loader.save(["a": .delete, "b": .delete, "c": .delete], mode: "quad", resumeAt: nil)
        #expect(try await loader.canReviewAgain() == false)
    }
}
