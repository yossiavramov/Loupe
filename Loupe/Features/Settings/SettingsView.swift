import SwiftUI

/// App settings. For now only an About section.
struct SettingsView: View {
    private let appInfo = AppInfo.current

    var body: some View {
        Form {
            Section("About") {
                LabeledContent("Version", value: appInfo.version)
                LabeledContent("Build", value: appInfo.build)
            }
        }
        .navigationTitle("Settings")
    }
}

#Preview {
    NavigationStack { SettingsView() }
}

#Preview("Right to left") {
    NavigationStack { SettingsView() }
        .environment(\.layoutDirection, .rightToLeft)
}
