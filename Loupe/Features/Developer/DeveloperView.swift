import SwiftUI
import UIKit

/// Hidden developer screen. Opened by a long press on the Version row in
/// Settings, in every build.
struct DeveloperView: View {
    @Environment(FeatureFlags.self) private var featureFlags
    @Environment(\.scenePhase) private var scenePhase
    @State private var photoAccessStatus = PhotoLibraryAccess.statusName

    private let appInfo = AppInfo.current

    var body: some View {
        @Bindable var featureFlags = featureFlags

        Form {
            Section("Feature Flags") {
                ForEach(FeatureFlags.toggles) { flag in
                    Toggle(isOn: $featureFlags[dynamicMember: flag.keyPath]) {
                        Text(flag.title)
                        Text(flag.summary)
                    }
                }
            }

            Section("Test Screens") {
                ForEach(DeveloperTestScreen.all) { screen in
                    NavigationLink {
                        screen.makeView()
                            .navigationTitle(Text(screen.title))
                            .navigationBarTitleDisplayMode(.inline)
                    } label: {
                        Label {
                            Text(screen.title)
                        } icon: {
                            Image(systemName: screen.systemImage)
                        }
                    }
                }
            }

            Section("Diagnostics") {
                LabeledContent("Version", value: appInfo.version)
                LabeledContent("Build", value: appInfo.build)
                LabeledContent("OS Version", value: "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)")
                LabeledContent("Photo Access", value: photoAccessStatus)
            }
            .textSelection(.enabled)
        }
        .navigationTitle("Developer")
        .onChange(of: scenePhase) {
            if scenePhase == .active { photoAccessStatus = PhotoLibraryAccess.statusName }
        }
    }
}

#Preview {
    NavigationStack { DeveloperView() }
        .environment(FeatureFlags(defaults: UserDefaults(suiteName: "preview")!))
}

#Preview("Right to left") {
    NavigationStack { DeveloperView() }
        .environment(FeatureFlags(defaults: UserDefaults(suiteName: "preview")!))
        .environment(\.layoutDirection, .rightToLeft)
}
