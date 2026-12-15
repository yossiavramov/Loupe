import SwiftUI
import Testing
@testable import Loupe

struct ColorSchemeTests {
    @Test func reversedSwapsLightAndDark() {
        #expect(ColorScheme.light.reversed == .dark)
        #expect(ColorScheme.dark.reversed == .light)
    }
}
