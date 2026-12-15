import SwiftUI

extension View {
    /// Shows the "Library Updated" bubble at the bottom when media was added
    /// or removed. Tapping it reloads the library; until then the screen
    /// keeps working with what it already has.
    func libraryUpdatedBubble() -> some View {
        modifier(LibraryUpdatedBubbleModifier())
    }
}

private struct LibraryUpdatedBubbleModifier: ViewModifier {
    @Environment(LibraryModel.self) private var library

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if library.hasPendingUpdate {
                    LibraryUpdatedBubble {
                        Task { await library.applyUpdate() }
                    }
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.default, value: library.hasPendingUpdate)
    }
}

/// A small floating capsule that says the library changed.
///
/// A system glass button that always uses the opposite color scheme from
/// the app (dark in light mode, light in dark mode), so it stands out from
/// the screen behind it.
struct LibraryUpdatedBubble: View {
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            Label("Library Updated", systemImage: "arrow.clockwise")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
        }
        // Plain .glass is see-through, so it looks mid-gray in both modes.
        // Prominent glass filled with the background color of the reversed
        // scheme gives a dark bubble in light mode and a light one in dark.
        .buttonStyle(.glassProminent)
        .tint(Color(uiColor: .systemBackground))
        .foregroundStyle(.primary)
        .environment(\.colorScheme, colorScheme.reversed)
        .accessibilityHint(Text("Reloads your photos and videos."))
    }
}

#Preview {
    Color.gray.opacity(0.2)
        .overlay(alignment: .bottom) {
            LibraryUpdatedBubble {}.padding(.bottom, 16)
        }
}

#Preview("Dark mode") {
    Color.gray.opacity(0.2)
        .overlay(alignment: .bottom) {
            LibraryUpdatedBubble {}.padding(.bottom, 16)
        }
        .preferredColorScheme(.dark)
}

#Preview("Right to left") {
    Color.gray.opacity(0.2)
        .overlay(alignment: .bottom) {
            LibraryUpdatedBubble {}.padding(.bottom, 16)
        }
        .environment(\.layoutDirection, .rightToLeft)
}
