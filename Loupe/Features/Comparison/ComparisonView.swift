import SwiftUI

/// The screen of the comparison modes: Side by Side (2 photos), Trio (3)
/// and Quad (4, in a 2x2 grid).
///
/// Shows the next photos of the mode's review queue, and loads the set
/// after them ahead of time so Next is instant.
struct ComparisonView: View {
    let mode: ReviewMode
    /// How many photos are shown at once.
    let size: Int

    @Environment(\.reviewQueueLoader) private var loader
    @Environment(LibraryModel.self) private var library
    @Environment(PhotoAccessModel.self) private var photoAccess
    @Environment(\.displayScale) private var displayScale

    @State private var queue: ReviewQueue?
    @State private var current: [MediaInfo] = []
    /// The queue after taking the next set, and that set, loaded ahead.
    @State private var upcoming: (queue: ReviewQueue, set: [MediaInfo])?
    @State private var containerSize: CGSize = .zero

    var body: some View {
        VStack(spacing: 16) {
            photos
            Button("Next") { showNext() }
                .buttonStyle(.loupeProminent)
                .disabled(current.isEmpty)
        }
        .padding()
        .requiresPhotoAccess()
        .task(id: LoadKey(mode: mode, loadCount: library.loadCount, canRead: photoAccess.status.canRead)) {
            await loadQueue()
        }
        .onDisappear { PhotoImages.shared.stopPrefetching() }
    }

    @ViewBuilder
    private var photos: some View {
        Group {
            if queue != nil, current.isEmpty {
                ContentUnavailableView("No Photos to Review", systemImage: "checkmark.circle")
            } else if size == 4 {
                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow { tile(0); tile(1) }
                    GridRow { tile(2); tile(3) }
                }
            } else {
                HStack(spacing: 8) {
                    ForEach(0..<size, id: \.self) { tile($0) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { containerSize = $0 }
    }

    @ViewBuilder
    private func tile(_ index: Int) -> some View {
        if index < current.count {
            PhotoThumbnail(media: current[index])
                .id(current[index].id)
        } else {
            Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// About the size of one tile in pixels, for loading the next set.
    private var tilePixelSize: CGSize {
        let columns = size == 4 ? 2 : size
        let rows = size == 4 ? 2 : 1
        return CGSize(
            width: containerSize.width / CGFloat(columns) * displayScale,
            height: containerSize.height / CGFloat(rows) * displayScale
        )
    }

    private func loadQueue() async {
        guard photoAccess.status.canRead, let loader else { return }
        do {
            var loaded = try await loader.load(mode: mode.rawValue)
            current = MediaInfo.load(loaded.takeSet(size: size, existing: MediaAvailability.existing))
            queue = loaded
            prepareUpcoming()
        } catch {
            print("Couldn't load the review queue: \(error)")
        }
    }

    private func showNext() {
        guard let upcoming else { return }
        queue = upcoming.queue
        current = upcoming.set
        prepareUpcoming()
    }

    /// Takes the set after the current one and starts loading its images.
    private func prepareUpcoming() {
        guard var next = queue else { return }
        let set = MediaInfo.load(next.takeSet(size: size, existing: MediaAvailability.existing))
        upcoming = (next, set)
        PhotoImages.shared.prefetch(set.map(\.id), targetSize: tilePixelSize)
    }
}

/// Reloads the queue when the mode changes, the library is reloaded
/// (Library Updated), or access is granted.
private struct LoadKey: Equatable {
    let mode: ReviewMode
    let loadCount: Int
    let canRead: Bool
}

#Preview {
    ComparisonView(mode: .trio, size: 3)
        .environment(PhotoAccessModel.preview(.full))
        .environment(LibraryModel.preview())
}
