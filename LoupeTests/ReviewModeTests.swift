import Testing
@testable import Loupe

struct ReviewModeTests {
    @Test func listsTheSixModesInOrder() {
        #expect(ReviewMode.allCases == [
            .sideBySide, .clusters, .bursts, .videosBySize, .screenshots, .markedForDeletion,
        ])
    }

    @Test func plannedStagesMatchThePlan() {
        let stages = ReviewMode.allCases.map(\.plannedStage)
        #expect(stages == [2, 6, 7, 7, 7, 4])
    }

    @Test func everyModeHasItsOwnSymbol() {
        let symbols = Set(ReviewMode.allCases.map(\.systemImage))
        #expect(symbols.count == ReviewMode.allCases.count)
    }
}
