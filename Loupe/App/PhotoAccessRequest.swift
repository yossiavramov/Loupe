import Photos
import SwiftUI

// TEMPORARY (Stage 0.3): asks for photo library access at launch, only to check
// that the system prompt shows the usage text. Stage 1 replaces this with the
// real permission flow. To remove it, delete this file and the
// `.requestPhotoAccessOnLaunch()` line in LoupeApp.swift.

extension View {
    /// Asks once for read-write photo library access when the view appears.
    /// Does nothing if the person has already answered.
    func requestPhotoAccessOnLaunch() -> some View {
        task {
            guard PHPhotoLibrary.authorizationStatus(for: .readWrite) == .notDetermined else { return }
            _ = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        }
    }
}
