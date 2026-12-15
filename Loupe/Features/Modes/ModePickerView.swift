import SwiftUI

/// The list of all modes, shown in a popover from the mode button (compact
/// width) or the "More" segment (regular width).
struct ModePickerView: View {
    let selection: ReviewMode
    let onSelect: (ReviewMode) -> Void

    var body: some View {
        List(ReviewMode.allCases) { mode in
            Button {
                onSelect(mode)
            } label: {
                HStack {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(mode.title)
                                .foregroundStyle(.primary)
                            Text(mode.summary)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: mode.systemImage)
                    }
                    Spacer()
                    if mode == selection {
                        Image(systemName: "checkmark")
                            .foregroundStyle(.tint)
                            .accessibilityHidden(true)
                    }
                }
            }
            .accessibilityAddTraits(mode == selection ? .isSelected : [])
        }
        .listStyle(.plain)
        .frame(minWidth: 340, idealWidth: 380, minHeight: 580)
    }
}

#Preview {
    ModePickerView(selection: .clusters) { _ in }
}
