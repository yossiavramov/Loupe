import SwiftUI

/// Loupe's main call-to-action button: a filled capsule in the accent color
/// with 16 points of padding on the sides and 8 points above and below the
/// text.
struct ProminentButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.tint, in: .capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
            .contentShape(.capsule)
    }
}

extension ButtonStyle where Self == ProminentButtonStyle {
    /// Loupe's main call-to-action button. See `ProminentButtonStyle`.
    static var loupeProminent: ProminentButtonStyle { ProminentButtonStyle() }
}

#Preview {
    VStack(spacing: 20) {
        Button("Allow Access") {}
        Button("Open Settings") {}
        Button(String("Disabled")) {}.disabled(true)
    }
    .buttonStyle(.loupeProminent)
}
