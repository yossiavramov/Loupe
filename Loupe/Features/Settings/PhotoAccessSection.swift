import Photos
import PhotosUI
import SwiftUI
import UIKit

/// The Photos section of Settings: shows the current access level and the
/// ways to change it.
struct PhotoAccessSection: View {
    @Environment(PhotoAccessModel.self) private var photoAccess
    @Environment(LibraryModel.self) private var library
    @Environment(\.openURL) private var openURL

    var body: some View {
        Section {
            LabeledContent("Access") { Text(photoAccess.status.title) }
            if photoAccess.status.canRead, let snapshot = library.snapshot {
                LabeledContent("Photos in Library") { Text(snapshot.photoCount, format: .number) }
                LabeledContent("Videos in Library") { Text(snapshot.videoCount, format: .number) }
            }
            switch photoAccess.status {
            case .notDetermined:
                Button("Allow Access") {
                    Task { await photoAccess.requestAccess() }
                }
            case .limited:
                Button("Choose Photos") {
                    Task { await LimitedLibraryPicker.present() }
                }
                openSettingsButton
            case .full, .denied:
                openSettingsButton
            case .restricted:
                EmptyView()
            }
        } header: {
            Text("Photos")
        } footer: {
            if photoAccess.status == .limited {
                Text("Loupe sees only the photos you chose. Allow full access in Settings to review your whole library.")
            }
        }
    }

    private var openSettingsButton: some View {
        Button("Change in Settings") {
            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
        }
    }
}

extension PhotoAccessStatus {
    /// A short name for the status, for the Settings row.
    var title: LocalizedStringResource {
        switch self {
        case .notDetermined: "Not Asked Yet"
        case .full: "Full Access"
        case .limited: "Limited Access"
        case .denied: "Not Allowed"
        case .restricted: "Restricted"
        }
    }
}

/// Shows the system sheet that changes which photos Loupe may use.
///
/// PhotoKit offers it only for a UIKit view controller, so this presents it
/// from the top view controller of the active window.
enum LimitedLibraryPicker {
    static func present() async {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        guard var controller = scene?.keyWindow?.rootViewController else { return }
        while let presented = controller.presentedViewController { controller = presented }
        _ = await PHPhotoLibrary.shared().presentLimitedLibraryPicker(from: controller)
    }
}

#Preview("Limited") {
    NavigationStack { Form { PhotoAccessSection() } }
        .environment(PhotoAccessModel.preview(.limited))
        .environment(LibraryModel.preview())
}

#Preview("Not asked yet, right to left") {
    NavigationStack { Form { PhotoAccessSection() } }
        .environment(PhotoAccessModel.preview(.notDetermined))
        .environment(LibraryModel.preview())
        .environment(\.layoutDirection, .rightToLeft)
}
