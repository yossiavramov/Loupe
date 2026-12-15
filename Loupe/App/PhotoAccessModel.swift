import Observation

/// The app's photo access state, shared by every screen.
///
/// Loupe never asks at launch. It asks only when the person taps
/// Allow Access, and rereads the status whenever the app becomes active,
/// which picks up changes made in the Settings app.
@Observable
final class PhotoAccessModel {
    private(set) var status: PhotoAccessStatus
    private let authorizer: any PhotoAuthorizing

    init(authorizer: any PhotoAuthorizing = SystemPhotoAuthorizer()) {
        self.authorizer = authorizer
        self.status = authorizer.currentStatus()
    }

    /// Rereads the status without asking the person.
    func refresh() {
        status = authorizer.currentStatus()
    }

    /// Shows the system prompt (only if the person hasn't answered yet).
    func requestAccess() async {
        status = await authorizer.requestAccess()
    }
}

#if DEBUG
/// A fixed status for previews and tests. Asking for access grants full access.
nonisolated struct FixedPhotoAuthorizer: PhotoAuthorizing {
    let status: PhotoAccessStatus

    func currentStatus() -> PhotoAccessStatus { status }
    func requestAccess() async -> PhotoAccessStatus {
        status == .notDetermined ? .full : status
    }
}

extension PhotoAccessModel {
    /// A model stuck on one status, for previews.
    static func preview(_ status: PhotoAccessStatus) -> PhotoAccessModel {
        PhotoAccessModel(authorizer: FixedPhotoAuthorizer(status: status))
    }
}
#endif
