import SwiftUI

extension EnvironmentValues {
    /// Builds each mode's review queue. Nil in previews, where screens show
    /// no photos.
    @Entry var reviewQueueLoader: ReviewQueueLoader?
}
