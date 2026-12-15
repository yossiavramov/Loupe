import SwiftUI

/// App settings: photo access and About.
struct SettingsView: View {
    private let appInfo = AppInfo.current

    var body: some View {
        Form {
            PhotoAccessSection()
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
        .environment(PhotoAccessModel.preview(.full))
        .environment(LibraryModel.preview())
}

#Preview("Right to left") {
    NavigationStack { SettingsView() }
        .environment(PhotoAccessModel.preview(.limited))
        .environment(LibraryModel.preview())
        .environment(\.layoutDirection, .rightToLeft)
}
