import SwiftUI

extension ColorScheme {
    /// The other color scheme: dark for light, light for dark.
    nonisolated var reversed: ColorScheme {
        switch self {
        case .light: .dark
        case .dark: .light
        @unknown default: self
        }
    }
}
