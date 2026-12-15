import SwiftUI

/// The home screen: lists the review modes.
///
/// Large cards in a grid when there's room (iPad full screen or wide Split View),
/// and a plain list in compact width (narrow Split View, Slide Over, iPhone).
struct ModesView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        Group {
            if horizontalSizeClass == .compact {
                list
            } else {
                grid
            }
        }
        .navigationTitle("Modes")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                NavigationLink(value: Route.settings) {
                    Label("Settings", systemImage: "gearshape")
                }
            }
        }
    }

    private var list: some View {
        List(ReviewMode.allCases) { mode in
            NavigationLink(value: Route.mode(mode)) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(mode.title)
                        Text(mode.summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: mode.systemImage)
                }
            }
        }
    }

    private var grid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 20)], spacing: 20) {
                ForEach(ReviewMode.allCases) { mode in
                    NavigationLink(value: Route.mode(mode)) {
                        ModeCard(mode: mode)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(24)
        }
    }
}

/// A large tappable card for one mode, used in the grid layout.
private struct ModeCard: View {
    let mode: ReviewMode

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: mode.systemImage)
                .font(.largeTitle)
                .foregroundStyle(.tint)
                // Same height for every symbol, so the titles line up across cards.
                .frame(height: 44, alignment: .leading)
            Text(mode.title)
                .font(.title2.bold())
            Text(mode.summary)
                .font(.body)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 180, alignment: .topLeading)
        .padding(20)
        .background(.background.secondary, in: .rect(cornerRadius: 20))
        .contentShape(.rect(cornerRadius: 20))
    }
}

#Preview {
    NavigationStack { ModesView() }
}

#Preview("Right to left") {
    NavigationStack { ModesView() }
        .environment(\.layoutDirection, .rightToLeft)
}
