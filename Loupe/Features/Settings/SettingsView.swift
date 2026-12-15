import SwiftUI

/// App settings. For now only an About section.
///
/// A long press on the Version row opens the hidden Developer screen.
struct SettingsView: View {
    private let appInfo = AppInfo.current
    @State private var isShowingDeveloper = false

    var body: some View {
        Form {
            Section("About") {
                LabeledContent("Version", value: appInfo.version)
                    .contentShape(.rect)
                    .onLongPressGesture { isShowingDeveloper = true }
                    .accessibilityAction(named: Text("Open Developer Menu")) { isShowingDeveloper = true }
                LabeledContent("Build", value: appInfo.build)
            }
        }
        .navigationTitle("Settings")
        .navigationDestination(isPresented: $isShowingDeveloper) {
            DeveloperView()
        }
    }
}

#Preview {
    NavigationStack { SettingsView() }
        .environment(FeatureFlags(defaults: UserDefaults(suiteName: "preview")!))
}

#Preview("Right to left") {
    NavigationStack { SettingsView() }
        .environment(FeatureFlags(defaults: UserDefaults(suiteName: "preview")!))
        .environment(\.layoutDirection, .rightToLeft)
}
