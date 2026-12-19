import Testing
@testable import Loupe

struct ComparisonArrangementTests {
    let landscape = MediaInfo(id: "l", pixelWidth: 4000, pixelHeight: 3000, isLivePhoto: false)
    let portrait = MediaInfo(id: "p", pixelWidth: 3000, pixelHeight: 4000, isLivePhoto: false)
    let square = MediaInfo(id: "s", pixelWidth: 3000, pixelHeight: 3000, isLivePhoto: false)

    @Test func allLandscapeStacksInRows() {
        #expect(ComparisonArrangement.for([landscape, landscape, landscape], size: 3) == .rows)
        #expect(ComparisonArrangement.for([landscape, landscape], size: 2) == .rows)
    }

    @Test func allPortraitSitsInColumns() {
        #expect(ComparisonArrangement.for([portrait, portrait], size: 2) == .columns)
    }

    @Test func aMixSitsInColumns() {
        #expect(ComparisonArrangement.for([landscape, portrait, landscape], size: 3) == .columns)
        #expect(ComparisonArrangement.for([landscape, square], size: 2) == .columns)
    }

    @Test func quadIsAlwaysAGrid() {
        #expect(ComparisonArrangement.for([landscape, landscape, landscape, landscape], size: 4) == .grid)
    }
}
