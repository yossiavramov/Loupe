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
}
