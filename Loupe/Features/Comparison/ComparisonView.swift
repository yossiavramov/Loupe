import SwiftUI

/// The screen of the comparison modes: Side by Side (2 photos), Trio (3)
/// and Quad (4, in a 2x2 grid).
///
/// Every photo starts as Keep; its buttons switch it to Delete. Next saves
/// the set and shows the next one, which was loaded ahead of time.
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
    @State private var decisions: [String: Decision] = [:]
    /// The queue after taking the next set, and that set, loaded ahead.
    @State private var upcoming: (queue: ReviewQueue, set: [MediaInfo])?
    @State private var containerSize: CGSize = .zero
    @State private var pendingOrder: ReviewOrder?
    /// Whether the caught-up screen offers to review again.
    @State private var canReviewAgain = false
    /// The photo open full screen.
    @State private var fullScreen: MediaInfo?

    var body: some View {
        VStack(spacing: 16) {
            photos
            bottomBar
        }
        .padding()
        .requiresPhotoAccess()
        .task(id: LoadKey(mode: mode, loadCount: library.loadCount, canRead: photoAccess.status.canRead)) {
            await loadQueue()
        }
        .onDisappear { PhotoImages.shared.stopPrefetching() }
        .fullScreenCover(item: $fullScreen) { media in
            PhotoFullScreenView(media: media, decision: binding(for: media.id))
        }
        .confirmationDialog(
            "Start a New Review?",
            isPresented: Binding(get: { pendingOrder != nil }, set: { if !$0 { pendingOrder = nil } }),
            titleVisibility: .visible,
            presenting: pendingOrder
        ) { order in
            Button("Start New Review") { Task { await changeOrder(to: order) } }
        } message: { _ in
            Text("Changing the order starts over with every photo not marked for deletion, including ones you already kept.")
        }
    }

    // MARK: Photos

    @ViewBuilder
    private var photos: some View {
        Group {
            if queue != nil, current.isEmpty {
                CaughtUpView(canReviewAgain: canReviewAgain) {
                    Task { await reviewAgain() }
                }
            } else {
                switch ComparisonArrangement.for(current, size: size) {
                case .grid:
                    Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                        GridRow { tile(0); tile(1) }
                        GridRow { tile(2); tile(3) }
                    }
                case .rows:
                    VStack(spacing: 12) {
                        ForEach(0..<current.count, id: \.self) { tile($0) }
                    }
                case .columns:
                    HStack(spacing: 12) {
                        ForEach(0..<current.count, id: \.self) { tile($0) }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { containerSize = $0 }
    }

    @ViewBuilder
    private func tile(_ index: Int) -> some View {
        if index < current.count {
            let media = current[index]
            ComparisonTile(media: media, decision: binding(for: media.id)) {
                fullScreen = media
            }
            .id(media.id)
        } else {
            Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func binding(for id: String) -> Binding<Decision> {
        Binding(
            get: { decisions[id] ?? .keep },
            set: { decisions[id] = $0 }
        )
    }

    // MARK: Bottom bar

    private var bottomBar: some View {
        ZStack {
            Button("Next") { showNext() }
                .buttonStyle(.loupeProminent)
                .disabled(current.isEmpty)
                .opacity(queue != nil && current.isEmpty ? 0 : 1)
            HStack {
                orderMenu
                Spacer()
            }
        }
    }

    private var orderMenu: some View {
        Menu {
            Picker("Order", selection: Binding(
                get: { queue?.order ?? .oldestFirst },
                set: { if $0 != queue?.order { pendingOrder = $0 } }
            )) {
                Text("Oldest First").tag(ReviewOrder.oldestFirst)
                Text("Newest First").tag(ReviewOrder.newestFirst)
            }
        } label: {
            Label("Order", systemImage: "arrow.up.arrow.down")
        }
        .disabled(queue == nil)
    }

    // MARK: Loading and saving

    /// About the size of one tile in pixels, for loading a set ahead.
    private func tilePixelSize(for set: [MediaInfo]) -> CGSize {
        let (columns, rows): (Int, Int) = switch ComparisonArrangement.for(set, size: size) {
        case .grid: (2, 2)
        case .rows: (1, size)
        case .columns: (size, 1)
        }
        return CGSize(
            width: containerSize.width / CGFloat(columns) * displayScale,
            height: containerSize.height / CGFloat(rows) * displayScale
        )
    }

    private func loadQueue() async {
        guard photoAccess.status.canRead, let loader else { return }
        do {
            show(try await loader.load(mode: mode.rawValue))
        } catch {
            print("Couldn't load the review queue: \(error)")
        }
    }

    private func reviewAgain() async {
        guard let loader else { return }
        do {
            show(try await loader.reviewAgain(mode.rawValue))
        } catch {
            print("Couldn't start reviewing again: \(error)")
        }
    }

    private func changeOrder(to order: ReviewOrder) async {
        guard let loader else { return }
        do {
            show(try await loader.changeOrder(of: mode.rawValue, to: order))
        } catch {
            print("Couldn't change the order: \(error)")
        }
    }

    /// Shows the first set of a freshly loaded queue.
    private func show(_ loaded: ReviewQueue) {
        var loaded = loaded
        current = MediaInfo.load(loaded.takeSet(size: size, existing: MediaAvailability.existing))
        decisions = [:]
        queue = loaded
        prepareUpcoming()
        if current.isEmpty { checkReviewAgain() }
    }

    /// Saves the current set, then shows the one loaded ahead.
    private func showNext() {
        guard let upcoming else { return }
        let saved = Dictionary(uniqueKeysWithValues: current.map { ($0.id, decisions[$0.id] ?? .keep) })
        let resumeAt = upcoming.set.first?.id
        let mode = mode.rawValue
        let saving = Task {
            do {
                try await loader?.save(saved, mode: mode, resumeAt: resumeAt)
            } catch {
                print("Couldn't save the decisions: \(error)")
            }
        }
        queue = upcoming.queue
        current = upcoming.set
        decisions = [:]
        prepareUpcoming()
        if current.isEmpty { checkReviewAgain(after: saving) }
    }

    /// Decides whether the caught-up screen offers to review again, once
    /// `saving` (the last set's decisions) is done.
    private func checkReviewAgain(after saving: Task<Void, Never>? = nil) {
        canReviewAgain = false
        guard let loader else { return }
        Task {
            await saving?.value
            canReviewAgain = (try? await loader.canReviewAgain()) ?? false
        }
    }

    /// Takes the set after the current one and starts loading its images.
    private func prepareUpcoming() {
        guard var next = queue else { return }
        let set = MediaInfo.load(next.takeSet(size: size, existing: MediaAvailability.existing))
        upcoming = (next, set)
        PhotoImages.shared.prefetch(set.map(\.id), targetSize: tilePixelSize(for: set))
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
