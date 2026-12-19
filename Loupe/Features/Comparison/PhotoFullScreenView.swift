import SwiftUI

/// One photo of a comparison set at full quality, to check its detail.
///
/// Pinch or double tap to zoom. The Keep and Delete buttons are the same
/// as under the photo in the set.
struct PhotoFullScreenView: View {
    let media: MediaInfo
    @Binding var decision: Decision

    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var isFullQuality = false
    @State private var downloadProgress: Double?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let image {
                ZoomableImage(image: image)
                    .ignoresSafeArea()
                    .accessibilityLabel(media.isLivePhoto ? Text("Live Photo") : Text("Photo"))
            }
            if !isFullQuality {
                loadingIndicator
            }
        }
        .overlay(alignment: .topLeading) {
            Button("Close", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .padding()
        }
        .overlay(alignment: .bottom) {
            DecisionButtons(decision: $decision)
                .padding(8)
                .glassEffect(.regular, in: .capsule)
                .padding(.bottom)
        }
        .environment(\.colorScheme, .dark)
        .task { await load() }
    }

    @ViewBuilder
    private var loadingIndicator: some View {
        Group {
            if let downloadProgress {
                ProgressView(value: downloadProgress)
            } else {
                ProgressView()
            }
        }
        .progressViewStyle(.circular)
        .padding(12)
        .background(.regularMaterial, in: .circle)
        .accessibilityLabel(Text("Loading full quality"))
    }

    private func load() async {
        let stream = PhotoImages.shared.fullImage(for: media.id) { value in
            downloadProgress = value
        }
        for await loaded in stream {
            image = loaded
        }
        isFullQuality = true
    }
}
