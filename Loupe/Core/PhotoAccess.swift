import Photos

/// How much of the photo library Loupe may use.
///
/// A simpler view of `PHAuthorizationStatus` for read-write access, which is
/// the level Loupe needs (reading now, deleting confirmed items later).
nonisolated enum PhotoAccessStatus: Sendable, Equatable {
    /// The person hasn't been asked yet.
    case notDetermined
    /// Loupe can use every photo and video.
    case full
    /// Loupe can use only the photos the person picked.
    case limited
    /// The person said no. Only the Settings app can change it.
    case denied
    /// Access is blocked for this device, for example by Screen Time or a
    /// management profile. The person may not be able to change it.
    case restricted

    init(_ status: PHAuthorizationStatus) {
        switch status {
        case .notDetermined: self = .notDetermined
        case .authorized: self = .full
        case .limited: self = .limited
        case .denied: self = .denied
        case .restricted: self = .restricted
        @unknown default: self = .denied
        }
    }

    /// True when Loupe can read at least part of the library.
    var canRead: Bool {
        switch self {
        case .full, .limited: true
        case .notDetermined, .denied, .restricted: false
        }
    }
}

/// Reads and requests photo library authorization.
///
/// A protocol so tests can swap in a fake instead of the system prompt.
nonisolated protocol PhotoAuthorizing: Sendable {
    /// The current status, without asking the person.
    func currentStatus() -> PhotoAccessStatus
    /// Shows the system prompt if the person hasn't answered yet, and
    /// returns the resulting status.
    func requestAccess() async -> PhotoAccessStatus
}

/// The real `PHPhotoLibrary` authorization.
nonisolated struct SystemPhotoAuthorizer: PhotoAuthorizing {
    func currentStatus() -> PhotoAccessStatus {
        PhotoAccessStatus(PHPhotoLibrary.authorizationStatus(for: .readWrite))
    }

    func requestAccess() async -> PhotoAccessStatus {
        PhotoAccessStatus(await PHPhotoLibrary.requestAuthorization(for: .readWrite))
    }
}
