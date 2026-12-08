import Foundation

/// The app's version and build number, read from the bundle's Info.plist.
///
/// Core code: Foundation only, no SwiftUI or UIKit. `nonisolated` because
/// the app target isolates everything to the main actor by default, and
/// Core types should be usable from any thread.
nonisolated struct AppInfo: Sendable, Equatable {
    /// The marketing version, such as "1.0" (`CFBundleShortVersionString`).
    let version: String
    /// The build number, such as "1" (`CFBundleVersion`).
    let build: String

    init(version: String, build: String) {
        self.version = version
        self.build = build
    }

    /// Reads the version and build from an Info.plist dictionary.
    /// Missing values become "?" so the UI never shows an empty string.
    init(infoDictionary: [String: Any]?) {
        self.version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        self.build = infoDictionary?["CFBundleVersion"] as? String ?? "?"
    }

    /// The running app's version and build.
    static var current: AppInfo {
        AppInfo(infoDictionary: Bundle.main.infoDictionary)
    }
}
