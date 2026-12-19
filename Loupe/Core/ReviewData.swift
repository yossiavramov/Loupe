import Foundation
import SwiftData

/// What the person decided about one photo or video.
nonisolated enum Decision: String, Codable, Sendable, CaseIterable {
    /// Keep it.
    case keep
    /// Delete it. Nothing is deleted until the person confirms on the
    /// Marked for Deletion screen.
    case delete
    /// Seen, but no decision yet. Lets a review skip what was already shown.
    case seen
}

// The models follow CloudKit's rules so iCloud sync can be turned on later
// (it needs a paid developer account): every property has a default value,
// nothing is unique, and there are no required relationships.

/// The saved decision for one photo or video. An item with no record is
/// undecided and unseen.
@Model
nonisolated final class MediaDecision {
    /// `PHAsset.localIdentifier`: identifies the item on this device only.
    var localIdentifier: String = ""
    /// `PHCloudIdentifier.archivalStringValue`: identifies the item across devices
    /// in the same iCloud Photos library. Nil when it isn't known.
    var cloudIdentifier: String?
    /// The raw value of `decision`, stored as a string for CloudKit.
    var decisionRawValue: String = Decision.seen.rawValue
    /// When the decision was last changed.
    var updatedAt: Date = Date.distantPast

    var decision: Decision {
        get { Decision(rawValue: decisionRawValue) ?? .seen }
        set { decisionRawValue = newValue.rawValue }
    }

    init(localIdentifier: String, cloudIdentifier: String?, decision: Decision, updatedAt: Date) {
        self.localIdentifier = localIdentifier
        self.cloudIdentifier = cloudIdentifier
        self.decisionRawValue = decision.rawValue
        self.updatedAt = updatedAt
    }
}

/// Where the person stopped in one review mode, so reopening the app
/// continues there.
@Model
nonisolated final class ReviewProgress {
    /// The mode's saved name (`ReviewMode.rawValue`).
    var mode: String = ""
    /// The item the mode was showing, as a `PHAsset.localIdentifier`.
    var currentItem: String?
    var updatedAt: Date = Date.distantPast

    init(mode: String, currentItem: String?, updatedAt: Date) {
        self.mode = mode
        self.currentItem = currentItem
        self.updatedAt = updatedAt
    }
}

/// The point in the library's change history that Loupe last caught up
/// to. One record (extra copies are removed).
@Model
nonisolated final class LibraryBookmark {
    /// An archived `PHPersistentChangeToken`.
    var token: Data?
    var updatedAt: Date = Date.distantPast

    init(token: Data?, updatedAt: Date) {
        self.token = token
        self.updatedAt = updatedAt
    }
}

/// Reads and writes decisions, review progress and the library bookmark.
///
/// An actor with its own model context, so saving never blocks the UI.
/// Screens that only display data can use `@Query` on the same container.
@ModelActor
actor ReviewStore {
    /// The models the store saves, for creating its container.
    static let models: [any PersistentModel.Type] = [MediaDecision.self, ReviewProgress.self, LibraryBookmark.self]

    /// The app's container: saved on this device only, never in iCloud.
    /// - Parameter url: where to save; nil uses the app's default location.
    /// - Parameter inMemory: keeps everything in memory (for tests and previews).
    static func makeContainer(url: URL? = nil, inMemory: Bool = false) throws -> ModelContainer {
        let configuration: ModelConfiguration
        if let url {
            configuration = ModelConfiguration(url: url, cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        }
        return try ModelContainer(for: Schema(models), configurations: configuration)
    }

    // MARK: Decisions

    /// Saves a decision, replacing any earlier one for the same item.
    func setDecision(
        _ decision: Decision,
        for localIdentifier: String,
        cloudIdentifier: String? = nil,
        at date: Date = .now
    ) throws {
        if let record = try records(for: localIdentifier).first {
            record.decision = decision
            record.updatedAt = date
            if let cloudIdentifier { record.cloudIdentifier = cloudIdentifier }
        } else {
            modelContext.insert(MediaDecision(
                localIdentifier: localIdentifier,
                cloudIdentifier: cloudIdentifier,
                decision: decision,
                updatedAt: date
            ))
        }
        try modelContext.save()
    }

    /// Makes an item undecided and unseen again.
    func clearDecision(for localIdentifier: String) throws {
        for record in try records(for: localIdentifier) { modelContext.delete(record) }
        try modelContext.save()
    }

    /// The decision for one item, or nil when it has none.
    func decision(for localIdentifier: String) throws -> Decision? {
        try records(for: localIdentifier).first?.decision
    }

    /// The decisions for many items at once. Items with no decision are left out.
    func decisions(for localIdentifiers: [String]) throws -> [String: Decision] {
        let wanted = Set(localIdentifiers)
        let descriptor = FetchDescriptor<MediaDecision>(
            predicate: #Predicate { wanted.contains($0.localIdentifier) }
        )
        var result: [String: Decision] = [:]
        for record in try modelContext.fetch(descriptor) {
            result[record.localIdentifier] = record.decision
        }
        return result
    }

    /// Every item with this decision, oldest decision first.
    func items(withDecision decision: Decision) throws -> [String] {
        let rawValue = decision.rawValue
        let descriptor = FetchDescriptor<MediaDecision>(
            predicate: #Predicate { $0.decisionRawValue == rawValue },
            sortBy: [SortDescriptor(\.updatedAt)]
        )
        return try modelContext.fetch(descriptor).map(\.localIdentifier)
    }

    /// Makes many items undecided and unseen again, for example because
    /// they were deleted from the library.
    func clearDecisions(for localIdentifiers: Set<String>) throws {
        guard !localIdentifiers.isEmpty else { return }
        let descriptor = FetchDescriptor<MediaDecision>(
            predicate: #Predicate { localIdentifiers.contains($0.localIdentifier) }
        )
        for record in try modelContext.fetch(descriptor) { modelContext.delete(record) }
        try modelContext.save()
    }

    /// Every item that has a decision.
    func allDecidedItems() throws -> [String] {
        try modelContext.fetch(FetchDescriptor<MediaDecision>()).map(\.localIdentifier)
    }

    /// Every saved decision, by item. If an item has extra copies, the
    /// newest wins.
    func allDecisions() throws -> [String: Decision] {
        let descriptor = FetchDescriptor<MediaDecision>(sortBy: [SortDescriptor(\.updatedAt)])
        var result: [String: Decision] = [:]
        for record in try modelContext.fetch(descriptor) {
            result[record.localIdentifier] = record.decision
        }
        return result
    }

    /// The records for one item, newest first. Removes extra copies, which
    /// can appear because CloudKit doesn't allow unique constraints.
    private func records(for localIdentifier: String) throws -> [MediaDecision] {
        let descriptor = FetchDescriptor<MediaDecision>(
            predicate: #Predicate { $0.localIdentifier == localIdentifier },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let found = try modelContext.fetch(descriptor)
        for duplicate in found.dropFirst() { modelContext.delete(duplicate) }
        return Array(found.prefix(1))
    }

    // MARK: Progress

    /// Saves where a mode stopped.
    func saveProgress(mode: String, currentItem: String?, at date: Date = .now) throws {
        let descriptor = FetchDescriptor<ReviewProgress>(
            predicate: #Predicate { $0.mode == mode },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let found = try modelContext.fetch(descriptor)
        for duplicate in found.dropFirst() { modelContext.delete(duplicate) }
        if let record = found.first {
            record.currentItem = currentItem
            record.updatedAt = date
        } else {
            modelContext.insert(ReviewProgress(mode: mode, currentItem: currentItem, updatedAt: date))
        }
        try modelContext.save()
    }

    /// Where a mode stopped, or nil when it hasn't started.
    func currentItem(forMode mode: String) throws -> String? {
        let descriptor = FetchDescriptor<ReviewProgress>(
            predicate: #Predicate { $0.mode == mode },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).first?.currentItem
    }

    // MARK: Library bookmark

    /// The bookmark saved by the last catch-up, or nil before the first one.
    func libraryBookmark() throws -> Data? {
        try bookmarkRecords().first?.token
    }

    /// Saves the bookmark, replacing the old one.
    func saveLibraryBookmark(_ token: Data, at date: Date = .now) throws {
        let found = try bookmarkRecords()
        for duplicate in found.dropFirst() { modelContext.delete(duplicate) }
        if let record = found.first {
            record.token = token
            record.updatedAt = date
        } else {
            modelContext.insert(LibraryBookmark(token: token, updatedAt: date))
        }
        try modelContext.save()
    }

    private func bookmarkRecords() throws -> [LibraryBookmark] {
        try modelContext.fetch(FetchDescriptor<LibraryBookmark>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        ))
    }
}
