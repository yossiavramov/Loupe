import Foundation
import Photos

/// What a screen needs to lay out one photo before its image loads.
nonisolated struct MediaInfo: Sendable, Equatable, Identifiable {
    /// `PHAsset.localIdentifier`.
    let id: String
    /// The photo's size in pixels, as it's displayed (rotation applied).
    let pixelWidth: Int
    let pixelHeight: Int
    let isLivePhoto: Bool

    /// Width divided by height; 1 when the size isn't known.
    var aspectRatio: Double {
        guard pixelWidth > 0, pixelHeight > 0 else { return 1 }
        return Double(pixelWidth) / Double(pixelHeight)
    }

    var orientation: Orientation {
        if pixelWidth > pixelHeight { .landscape }
        else if pixelWidth < pixelHeight { .portrait }
        else { .square }
    }

    enum Orientation: Sendable {
        case portrait, landscape, square
    }
}

extension MediaInfo {
    nonisolated init(_ asset: PHAsset) {
        self.init(
            id: asset.localIdentifier,
            pixelWidth: asset.pixelWidth,
            pixelHeight: asset.pixelHeight,
            isLivePhoto: asset.mediaSubtypes.contains(.photoLive)
        )
    }

    /// The info for each identifier that still exists, in the given order.
    nonisolated static func load(_ identifiers: [String]) -> [MediaInfo] {
        let result = PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: nil)
        var found: [String: MediaInfo] = [:]
        result.enumerateObjects { asset, _, _ in found[asset.localIdentifier] = MediaInfo(asset) }
        return identifiers.compactMap { found[$0] }
    }
}
