import Foundation
import Observation

/// Developer feature flags, saved in `UserDefaults`.
///
/// To add a flag:
/// 1. Add a `Bool` property with a `didSet` that saves it, like `showDebugInfo`.
/// 2. Read it in `init`.
/// 3. Add one line to `FeatureFlags.toggles` so it shows on the Developer screen.
@Observable
final class FeatureFlags {
    /// The app-wide instance, injected into the environment by `LoupeApp`.
    static let shared = FeatureFlags()

    @ObservationIgnored private let defaults: UserDefaults

    /// Sample flag: shows extra debug information in the UI. Nothing reads it yet.
    var showDebugInfo: Bool {
        didSet { defaults.set(showDebugInfo, forKey: Key.showDebugInfo) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        showDebugInfo = defaults.bool(forKey: Key.showDebugInfo)
    }

    private enum Key {
        static let showDebugInfo = "featureFlag.showDebugInfo"
    }
}

extension FeatureFlags {
    /// A flag as listed on the Developer screen.
    struct Toggle: Identifiable {
        let title: LocalizedStringResource
        let summary: LocalizedStringResource
        let keyPath: ReferenceWritableKeyPath<FeatureFlags, Bool>

        var id: ReferenceWritableKeyPath<FeatureFlags, Bool> { keyPath }
    }

    /// Every flag on the Developer screen, in order. One line per flag.
    static let toggles: [Toggle] = [
        Toggle(title: "Show Debug Info", summary: "Shows extra details on screen for debugging.", keyPath: \.showDebugInfo),
    ]
}
