import Photos
import PhotosUI
import SwiftUI

/// One photo, fit inside the space it's given without cropping, at the
/// sharpness that space needs.
///
/// A Live Photo shows a badge; pressing and holding it downloads the whole
/// Live Photo (from iCloud if needed) and plays it.
///
/// `decoration` is drawn over the photo itself (not the empty space around
/// it), aligned to its top trailing corner.
struct PhotoThumbnail<Decoration: View>: View {
    let media: MediaInfo
    @ViewBuilder var decoration: Decoration

    @Environment(\.displayScale) private var displayScale
    @State private var size: CGSize = .zero
    @State private var image: UIImage?
    @State private var livePhoto: PHLivePhoto?
    @State private var isPressing = false
    @State private var liveProgress: Double?

    var body: some View {
        Color.clear
            .aspectRatio(media.aspectRatio, contentMode: .fit)
            .overlay { content }
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .task(id: TargetSize(size: size, scale: displayScale)) { await loadImage() }
            .accessibilityElement()
            .accessibilityLabel(media.isLivePhoto ? Text("Live Photo") : Text("Photo"))
    }

    @ViewBuilder
    private var content: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                Rectangle().fill(.quaternary)
            }
            if isPressing, let livePhoto {
                LivePhotoPlayer(livePhoto: livePhoto)
            }
            if isPressing, let liveProgress, livePhoto == nil {
                ProgressView(value: liveProgress)
                    .progressViewStyle(.circular)
                    .padding(12)
                    .background(.regularMaterial, in: .circle)
            }
        }
        .overlay(alignment: .topTrailing) { decoration }
        .overlay(alignment: .topLeading) {
            if media.isLivePhoto {
                Image(systemName: "livephoto")
                    .font(.footnote.weight(.semibold))
                    .padding(6)
                    .background(.regularMaterial, in: .circle)
                    .padding(8)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(.rect)
        .onLongPressGesture(minimumDuration: 0.25) {
            guard media.isLivePhoto else { return }
            isPressing = true
            Task { await loadLivePhoto() }
        } onPressingChanged: { pressing in
            if !pressing { isPressing = false }
        }
    }

    private var pixelSize: CGSize {
        CGSize(width: size.width * displayScale, height: size.height * displayScale)
    }

    private func loadImage() async {
        guard size.width > 0, size.height > 0 else { return }
        for await loaded in PhotoImages.shared.images(for: media.id, targetSize: pixelSize) {
            image = loaded
        }
    }

    private func loadLivePhoto() async {
        guard livePhoto == nil, liveProgress == nil else { return }
        liveProgress = 0
        livePhoto = await PhotoImages.shared.livePhoto(for: media.id, targetSize: pixelSize) { value in
            liveProgress = value
        }
        liveProgress = nil
    }
}

extension PhotoThumbnail where Decoration == EmptyView {
    init(media: MediaInfo) {
        self.init(media: media) { EmptyView() }
    }
}

/// The size an image is loaded at. Rounded, so tiny layout changes don't
/// reload the image.
private struct TargetSize: Equatable {
    let width: Int
    let height: Int

    init(size: CGSize, scale: CGFloat) {
        width = Int((size.width * scale / 16).rounded())
        height = Int((size.height * scale / 16).rounded())
    }
}

/// Plays a Live Photo once, from the start, with its sound.
private struct LivePhotoPlayer: UIViewRepresentable {
    let livePhoto: PHLivePhoto

    func makeUIView(context: Context) -> PHLivePhotoView {
        let view = PHLivePhotoView()
        view.contentMode = .scaleAspectFit
        view.livePhoto = livePhoto
        view.startPlayback(with: .full)
        return view
    }

    func updateUIView(_ view: PHLivePhotoView, context: Context) {
        if view.livePhoto !== livePhoto {
            view.livePhoto = livePhoto
            view.startPlayback(with: .full)
        }
    }

    static func dismantleUIView(_ view: PHLivePhotoView, coordinator: ()) {
        view.stopPlayback()
    }
}
