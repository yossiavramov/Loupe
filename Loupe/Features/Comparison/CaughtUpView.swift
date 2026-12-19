import SwiftUI

/// Shown when a review has gone through every photo.
///
/// Offers to review again every photo not marked for deletion, when there
/// is any.
struct CaughtUpView: View {
    let canReviewAgain: Bool
    let onReviewAgain: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("You're All Caught Up", systemImage: "checkmark.circle")
        } description: {
            Text("You've reviewed every photo. New photos will show up here.")
                .balancedLines()
        } actions: {
            if canReviewAgain {
                Button("Review Again", action: onReviewAgain)
                    .buttonStyle(.loupeProminent)
                Text("Goes through every photo you didn't mark for deletion, from the beginning.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .balancedLines()
            }
        }
    }
}

#Preview {
    CaughtUpView(canReviewAgain: true) {}
}

#Preview("Right to left") {
    CaughtUpView(canReviewAgain: true) {}
        .environment(\.layoutDirection, .rightToLeft)
}
