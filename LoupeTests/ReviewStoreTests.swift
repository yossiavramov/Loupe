import Foundation
import SwiftData
import Testing
@testable import Loupe

struct ReviewStoreTests {
    func makeStore() throws -> ReviewStore {
        ReviewStore(modelContainer: try ReviewStore.makeContainer(inMemory: true))
    }

    @Test func anItemStartsUndecided() async throws {
        let store = try makeStore()
        #expect(try await store.decision(for: "a") == nil)
    }

    @Test(arguments: Decision.allCases)
    func savesEachDecision(decision: Decision) async throws {
        let store = try makeStore()
        try await store.setDecision(decision, for: "a")
        #expect(try await store.decision(for: "a") == decision)
    }

    @Test func changingADecisionKeepsOneRecord() async throws {
        let store = try makeStore()
        try await store.setDecision(.keep, for: "a", cloudIdentifier: "cloud-a")
        try await store.setDecision(.delete, for: "a")
        #expect(try await store.decision(for: "a") == .delete)
        #expect(try await store.items(withDecision: .delete) == ["a"])
        #expect(try await store.items(withDecision: .keep).isEmpty)
    }

    @Test func clearingMakesAnItemUndecidedAgain() async throws {
        let store = try makeStore()
        try await store.setDecision(.seen, for: "a")
        try await store.clearDecision(for: "a")
        #expect(try await store.decision(for: "a") == nil)
    }

    @Test func readsManyDecisionsAtOnce() async throws {
        let store = try makeStore()
        try await store.setDecision(.keep, for: "a")
        try await store.setDecision(.delete, for: "b")
        try await store.setDecision(.seen, for: "c")
        let found = try await store.decisions(for: ["a", "b", "d"])
        #expect(found == ["a": .keep, "b": .delete])
    }

    @Test func listsItemsOldestDecisionFirst() async throws {
        let store = try makeStore()
        try await store.setDecision(.delete, for: "late", at: Date(timeIntervalSince1970: 200))
        try await store.setDecision(.delete, for: "early", at: Date(timeIntervalSince1970: 100))
        try await store.setDecision(.keep, for: "kept", at: Date(timeIntervalSince1970: 150))
        #expect(try await store.items(withDecision: .delete) == ["early", "late"])
    }

    @Test func remembersProgressPerMode() async throws {
        let store = try makeStore()
        #expect(try await store.currentItem(forMode: "swipe") == nil)
        try await store.saveProgress(mode: "swipe", currentItem: "a")
        try await store.saveProgress(mode: "sideBySide", currentItem: "x")
        try await store.saveProgress(mode: "swipe", currentItem: "b")
        #expect(try await store.currentItem(forMode: "swipe") == "b")
        #expect(try await store.currentItem(forMode: "sideBySide") == "x")
    }

    @Test func survivesReopening() async throws {
        let url = URL.temporaryDirectory.appending(path: "ReviewStoreTests-\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: url) }

        let first = ReviewStore(modelContainer: try ReviewStore.makeContainer(url: url))
        try await first.setDecision(.delete, for: "a", cloudIdentifier: "cloud-a")
        try await first.saveProgress(mode: "swipe", currentItem: "a")

        let reopened = ReviewStore(modelContainer: try ReviewStore.makeContainer(url: url))
        #expect(try await reopened.decision(for: "a") == .delete)
        #expect(try await reopened.currentItem(forMode: "swipe") == "a")
    }
}
