import SwiftUI
import UIKit

/// An image that fits the screen and can be zoomed with a pinch or a double
/// tap, and moved around while zoomed.
///
/// Replacing the image with a sharper one of the same photo keeps the zoom
/// and position, so the full-quality image can arrive while the person is
/// already zoomed in.
struct ZoomableImage: UIViewRepresentable {
    let image: UIImage

    func makeUIView(context: Context) -> ZoomingScrollView {
        ZoomingScrollView()
    }

    func updateUIView(_ view: ZoomingScrollView, context: Context) {
        view.setImage(image)
    }
}

/// The scroll view behind `ZoomableImage`.
final class ZoomingScrollView: UIScrollView, UIScrollViewDelegate {
    private let imageView = UIImageView()
    /// The image's size in points when it fits the view (zoom scale 1).
    private var fittedSize: CGSize = .zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        delegate = self
        showsVerticalScrollIndicator = false
        showsHorizontalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        decelerationRate = .fast
        imageView.contentMode = .scaleAspectFit
        addSubview(imageView)

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap))
        doubleTap.numberOfTapsRequired = 2
        addGestureRecognizer(doubleTap)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func setImage(_ image: UIImage) {
        guard imageView.image !== image else { return }
        let isFirst = imageView.image == nil
        imageView.image = image
        updateZoomLimits()
        if isFirst { setNeedsLayout() }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let fitted = fittingSize()
        // A sharper image of the same photo can differ by a fraction of a
        // point; only a real change resets the zoom.
        if abs(fitted.width - fittedSize.width) > 1 || abs(fitted.height - fittedSize.height) > 1 {
            // The view or the photo's shape changed: start again from fit.
            fittedSize = fitted
            zoomScale = 1
            imageView.frame = CGRect(origin: .zero, size: fitted)
            contentSize = fitted
            updateZoomLimits()
        }
        centerImage()
    }

    /// The image's aspect-fit size inside the view.
    private func fittingSize() -> CGSize {
        guard let image = imageView.image, image.size.width > 0, image.size.height > 0,
              bounds.width > 0, bounds.height > 0 else { return .zero }
        let scale = min(bounds.width / image.size.width, bounds.height / image.size.height)
        return CGSize(width: image.size.width * scale, height: image.size.height * scale)
    }

    /// Allows zooming until one photo pixel covers three screen pixels, and
    /// at least to 4x.
    private func updateZoomLimits() {
        minimumZoomScale = 1
        guard let image = imageView.image, fittedSize.width > 0 else {
            maximumZoomScale = 4
            return
        }
        let pixelWidth = image.size.width * image.scale
        let screenScale = traitCollection.displayScale
        let oneToOne = pixelWidth / (fittedSize.width * screenScale)
        maximumZoomScale = max(4, oneToOne * 3)
    }

    /// Keeps the image centered when it's smaller than the view.
    private func centerImage() {
        let size = imageView.frame.size
        let horizontal = max((bounds.width - size.width) / 2, 0)
        let vertical = max((bounds.height - size.height) / 2, 0)
        contentInset = UIEdgeInsets(top: vertical, left: horizontal, bottom: vertical, right: horizontal)
    }

    @objc private func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        if zoomScale > 1.01 {
            setZoomScale(1, animated: true)
        } else {
            let point = gesture.location(in: imageView)
            let scale = min(3, maximumZoomScale)
            let size = CGSize(width: bounds.width / scale, height: bounds.height / scale)
            zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2,
                            width: size.width, height: size.height), animated: true)
        }
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }

    func scrollViewDidZoom(_ scrollView: UIScrollView) { centerImage() }
}
