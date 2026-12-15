import SwiftUI

extension View {
    /// Limits text to a readable width and evens out its lines.
    ///
    /// The text gets at most `maxWidth` points. Then it is made as narrow as
    /// possible without adding a line, so wrapped lines end up about the same
    /// length instead of a long line followed by a short one.
    func balancedLines(maxWidth: CGFloat = 440) -> some View {
        BalancedLinesLayout(maxWidth: maxWidth) { self }
    }
}

/// Finds the narrowest width that keeps the text's height (its line count)
/// the same as at the full width, with a binary search over widths.
private struct BalancedLinesLayout: Layout {
    let maxWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let text = subviews.first else { return .zero }
        let limit = min(proposal.width ?? maxWidth, maxWidth)
        let natural = text.sizeThatFits(ProposedViewSize(width: limit, height: nil))

        var tooNarrow: CGFloat = 0
        var wideEnough = natural.width
        while wideEnough - tooNarrow > 1 {
            let width = (tooNarrow + wideEnough) / 2
            let height = text.sizeThatFits(ProposedViewSize(width: width, height: nil)).height
            if height <= natural.height + 0.5 {
                wideEnough = width
            } else {
                tooNarrow = width
            }
        }
        let size = text.sizeThatFits(ProposedViewSize(width: wideEnough, height: nil))
        return CGSize(width: ceil(size.width), height: size.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(
            at: CGPoint(x: bounds.midX, y: bounds.midY),
            anchor: .center,
            proposal: ProposedViewSize(width: bounds.width, height: nil)
        )
    }
}

#Preview {
    VStack(spacing: 40) {
        Text(verbatim: "Loupe shows your photos and videos so you can decide what to keep. Nothing is deleted unless you confirm it.")
            .border(.red)
        Text(verbatim: "Loupe shows your photos and videos so you can decide what to keep. Nothing is deleted unless you confirm it.")
            .balancedLines()
            .border(.green)
    }
    .multilineTextAlignment(.center)
    .padding()
}
