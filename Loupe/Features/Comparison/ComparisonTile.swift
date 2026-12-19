import SwiftUI

/// One photo of a comparison set, with its Keep and Delete buttons below.
///
/// A photo set to Delete is dimmed and shows a trash badge.
struct ComparisonTile: View {
    let media: MediaInfo
    @Binding var decision: Decision
    /// Opens the photo full screen.
    let onOpen: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            PhotoThumbnail(media: media) {
                if decision == .delete {
                    // Dims the photo and marks it, on the photo itself.
                    Rectangle()
                        .fill(.background.opacity(0.6))
                        .overlay(alignment: .topTrailing) {
                            Image(systemName: "trash.fill")
                                .font(.title3)
                                .foregroundStyle(.white)
                                .padding(10)
                                .background(.red, in: .circle)
                                .padding(8)
                        }
                        .transition(.opacity)
                        .accessibilityHidden(true)
                }
            }
            .onTapGesture(perform: onOpen)
            .accessibilityValue(decision == .delete ? Text("Set to delete") : Text("Keep"))
            .accessibilityAddTraits(.isButton)
            .accessibilityHint(Text("Opens the photo full screen."))
            DecisionButtons(decision: $decision)
        }
        // The buttons stay right under the photo; the pair is centered in
        // the tile's space.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.snappy, value: decision)
    }
}

/// A Keep button and a Delete button; the chosen one is filled.
struct DecisionButtons: View {
    @Binding var decision: Decision

    var body: some View {
        HStack(spacing: 8) {
            choice(.keep, title: "Keep", systemImage: "checkmark", tint: .green)
            choice(.delete, title: "Delete", systemImage: "trash", tint: .red)
        }
        .controlSize(.regular)
    }

    @ViewBuilder
    private func choice(_ value: Decision, title: LocalizedStringKey, systemImage: String, tint: Color) -> some View {
        let isSelected = decision == value
        let button = Button {
            decision = value
        } label: {
            Label(title, systemImage: systemImage)
                .frame(minWidth: 80)
        }
        Group {
            if isSelected {
                button.buttonStyle(.borderedProminent)
            } else {
                button.buttonStyle(.bordered)
            }
        }
        .tint(tint)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    @Previewable @State var decision = Decision.keep
    DecisionButtons(decision: $decision)
        .padding()
}

#Preview("Right to left") {
    @Previewable @State var decision = Decision.delete
    DecisionButtons(decision: $decision)
        .padding()
        .environment(\.layoutDirection, .rightToLeft)
}
