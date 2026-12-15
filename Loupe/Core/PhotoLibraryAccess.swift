import Photos

/// Whether Loupe can read the photo library right now.
///
/// Minimal for Stage 0. Stage 1 replaces this with the real permission flow.
nonisolated enum PhotoLibraryAccess {
    /// True when the person allowed full or limited access.
    static var canRead: Bool {
        switch PHPhotoLibrary.authorizationStatus(for: .readWrite) {
        case .authorized, .limited: true
        case .notDetermined, .restricted, .denied: false
        @unknown default: false
        }
    }

    /// The read-write authorization status as a technical name, such as
    /// "authorized". For the Developer screen's diagnostics, so not localized.
    static var statusName: String {
        statusName(for: PHPhotoLibrary.authorizationStatus(for: .readWrite))
    }

    static func statusName(for status: PHAuthorizationStatus) -> String {
        switch status {
        case .notDetermined: "notDetermined"
        case .restricted: "restricted"
        case .denied: "denied"
        case .authorized: "authorized"
        case .limited: "limited"
        @unknown default: "unknown (\(status.rawValue))"
        }
    }
}
