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
/// It always uses the opposite color scheme from the app (dark in light
/// mode, light in dark mode), so it stands out from the screen behind it.
struct LibraryUpdatedBubble: View {
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            Label("Library Updated", systemImage: "arrow.clockwise")
        }
        .buttonStyle(BubbleButtonStyle())
        .environment(\.colorScheme, colorScheme == .dark ? .light : .dark)
        .accessibilityHint(Text("Reloads your photos and videos."))
    }
}

/// A solid capsule in the current color scheme's background color.
private struct BubbleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.background, in: .capsule)
            .contentShape(.capsule)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .shadow(color: .black.opacity(0.2), radius: 8, y: 2)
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
