import Foundation
import Photos
import Testing
@testable import Loupe

@MainActor
struct FeatureFlagsTests {
    /// A fresh, empty defaults suite for each test.
    private let defaults: UserDefaults = {
        let name = "FeatureFlagsTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }()

    @Test func flagsAreOffByDefault() {
        #expect(FeatureFlags(defaults: defaults).showDebugInfo == false)
    }

    @Test func aChangedFlagIsSavedForTheNextLaunch() {
        FeatureFlags(defaults: defaults).showDebugInfo = true
        #expect(FeatureFlags(defaults: defaults).showDebugInfo == true)
    }

    @Test func everyFlagIsListedOnce() {
        let keyPaths = FeatureFlags.toggles.map(\.keyPath)
        #expect(Set(keyPaths).count == keyPaths.count)
    }
}

struct PhotoLibraryAccessTests {
    @Test func statusNamesAreDistinct() {
        let statuses: [PHAuthorizationStatus] = [.notDetermined, .restricted, .denied, .authorized, .limited]
        let names = statuses.map(PhotoLibraryAccess.statusName(for:))
        #expect(Set(names).count == statuses.count)
    }
}
