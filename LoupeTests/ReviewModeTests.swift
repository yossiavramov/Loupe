import Testing
@testable import Loupe

struct ReviewModeTests {
    @Test func listsTheModesInOrder() {
        #expect(ReviewMode.allCases == [
            .compareTwo, .compareThree, .compareFour, .swipe, .clusters, .bursts, .videosBySize, .screenshots, .markedForDeletion,
        ])
    }

    @Test func plannedStagesMatchThePlan() {
        let stages = ReviewMode.allCases.map(\.plannedStage)
        #expect(stages == [2, 2, 2, nil, 6, 7, 7, 7, 4])
    }

    @Test func atMostThreeFeaturedModesForTheIPadSegments() {
        #expect(ReviewMode.featured.count <= 3)
        #expect(Set(ReviewMode.featured).count == ReviewMode.featured.count)
    }

    @Test func savedModeRoundTripsThroughItsRawValue() {
        for mode in ReviewMode.allCases {
            #expect(ReviewMode(rawValue: mode.rawValue) == mode)
        }
    }

    @Test func everyModeHasItsOwnSymbol() {
        let symbols = Set(ReviewMode.allCases.map(\.systemImage))
        #expect(symbols.count == ReviewMode.allCases.count)
    }
}
