import SwiftUI

/// Icon segments for the featured modes, plus a "More" segment.
///
/// A custom control instead of a segmented `Picker`, because "More" has to
/// respond to every tap, even when it's already the selected segment.
struct ModeSegmentedControl: View {
    let modes: [ReviewMode]
    let selection: ReviewMode
    let onSelect: (ReviewMode) -> Void
    let onMore: () -> Void

    var body: some View {
        HStack(spacing: 2) {
            ForEach(modes) { mode in
                segment(systemImage: mode.systemImage, isSelected: mode == selection) {
                    onSelect(mode)
                }
                .accessibilityLabel(Text(mode.title))
            }
            segment(systemImage: "ellipsis", isSelected: !modes.contains(selection), action: onMore)
                .accessibilityLabel(Text("More Modes"))
        }
        .padding(3)
        .background(.quaternary, in: .capsule)
    }

    private func segment(systemImage: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .frame(width: 48, height: 30)
                .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .background {
                    if isSelected {
                        Capsule().fill(.background)
                    }
                }
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    ModeSegmentedControl(modes: ReviewMode.featured, selection: .swipe, onSelect: { _ in }, onMore: {})
}

#Preview("Right to left") {
    ModeSegmentedControl(modes: ReviewMode.featured, selection: .bursts, onSelect: { _ in }, onMore: {})
        .environment(\.layoutDirection, .rightToLeft)
}
