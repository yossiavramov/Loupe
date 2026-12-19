import Photos
import Synchronization
import UIKit

/// Loads photo images and Live Photos for the screens, and loads upcoming
/// ones ahead of time.
///
/// One shared instance, so images loaded ahead of time are found again
/// when the screen asks for them (same size, same options).
@MainActor
final class PhotoImages {
    static let shared = PhotoImages()

    private let manager = PHCachingImageManager()
    /// What's being loaded ahead of time, so it can be stopped.
    private var prefetched: (assets: [PHAsset], size: CGSize)?

    private let imageOptions: PHImageRequestOptions = {
        let options = PHImageRequestOptions()
        // A quick low-quality image first, then the sharp one.
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        // Photos kept only in iCloud are downloaded.
        options.isNetworkAccessAllowed = true
        return options
    }()

    /// The photo's image, sized to fit `targetSize` (in pixels) without
    /// cropping. Yields a low-quality image first when the sharp one isn't
    /// ready, then the sharp one, then ends.
    func images(for id: String, targetSize: CGSize) -> AsyncStream<UIImage> {
        AsyncStream { continuation in
            guard let asset = Self.asset(id) else {
                continuation.finish()
                return
            }
            let requestID = manager.requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: .aspectFit,
                options: imageOptions
            ) { image, info in
                let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                if let image { continuation.yield(image) }
                if !isDegraded { continuation.finish() }
            }
            let manager = manager
            continuation.onTermination = { _ in
                Task { @MainActor in manager.cancelImageRequest(requestID) }
            }
        }
    }

    /// The photo at full quality (its original size), downloaded from
    /// iCloud if needed. Yields a lower-quality image first when the full
    /// one isn't ready, then the full one, then ends.
    /// - Parameter progress: called with 0...1 while it downloads.
    func fullImage(
        for id: String,
        progress: @escaping @MainActor (Double) -> Void = { _ in }
    ) -> AsyncStream<UIImage> {
        AsyncStream { continuation in
            guard let asset = Self.asset(id) else {
                continuation.finish()
                return
            }
            let options = PHImageRequestOptions()
            options.deliveryMode = .opportunistic
            options.isNetworkAccessAllowed = true
            options.version = .current
            options.progressHandler = { value, _, _, _ in
                Task { @MainActor in progress(value) }
            }
            // Not the caching manager: full-size images aren't worth keeping.
            let manager = PHImageManager.default()
            let requestID = manager.requestImage(
                for: asset,
                targetSize: PHImageManagerMaximumSize,
                contentMode: .default,
                options: options
            ) { image, info in
                let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                if let image { continuation.yield(image) }
                if !isDegraded { continuation.finish() }
            }
            continuation.onTermination = { _ in
                Task { @MainActor in manager.cancelImageRequest(requestID) }
            }
        }
    }

    /// Starts loading these photos at `targetSize` (in pixels), and stops
    /// loading the ones asked for before.
    func prefetch(_ ids: [String], targetSize: CGSize) {
        stopPrefetching()
        let assets = ids.compactMap(Self.asset)
        guard !assets.isEmpty, targetSize.width > 0, targetSize.height > 0 else { return }
        manager.startCachingImages(for: assets, targetSize: targetSize, contentMode: .aspectFit, options: imageOptions)
        prefetched = (assets, targetSize)
    }

    func stopPrefetching() {
        guard let prefetched else { return }
        manager.stopCachingImages(
            for: prefetched.assets,
            targetSize: prefetched.size,
            contentMode: .aspectFit,
            options: imageOptions
        )
        self.prefetched = nil
    }

    /// The whole Live Photo (image and movie), downloaded from iCloud if
    /// needed. Nil when it isn't a Live Photo or can't be loaded.
    /// - Parameter progress: called with 0...1 while it downloads.
    func livePhoto(
        for id: String,
        targetSize: CGSize,
        progress: @escaping @MainActor (Double) -> Void = { _ in }
    ) async -> PHLivePhoto? {
        guard let asset = Self.asset(id), asset.mediaSubtypes.contains(.photoLive) else { return nil }
        let options = PHLivePhotoRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        options.progressHandler = { value, _, _, _ in
            Task { @MainActor in progress(value) }
        }
        let manager = manager
        let request = RequestID()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<PHLivePhoto?, Never>) in
                var resumed = false
                let id = manager.requestLivePhoto(
                    for: asset,
                    targetSize: targetSize,
                    contentMode: .aspectFit,
                    options: options
                ) { livePhoto, info in
                    let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                    guard !isDegraded, !resumed else { return }
                    resumed = true
                    continuation.resume(returning: livePhoto)
                }
                request.value.withLock { $0 = id }
            }
        } onCancel: {
            if let id = request.value.withLock({ $0 }) {
                Task { @MainActor in manager.cancelImageRequest(id) }
            }
        }
    }

    private static func asset(_ id: String) -> PHAsset? {
        PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil).firstObject
    }
}

/// A request id that a cancellation handler can read from any thread.
private nonisolated final class RequestID: Sendable {
    let value = Mutex<PHImageRequestID?>(nil)
}
