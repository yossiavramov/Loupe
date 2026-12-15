import SwiftUI

/// Placeholder shown for modes that later stages will build.
struct ComingSoonView: View {
    let mode: ReviewMode

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(mode.title)
            } icon: {
                Image(systemName: mode.systemImage)
            }
        } description: {
            Text("Coming in stage \(mode.plannedStage)")
        }
        .navigationTitle(Text(mode.title))
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { ComingSoonView(mode: .clusters) }
}
