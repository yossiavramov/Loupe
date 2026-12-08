import Testing
@testable import Loupe

struct AppInfoTests {
    @Test func readsVersionAndBuild() {
        let info = AppInfo(infoDictionary: [
            "CFBundleShortVersionString": "1.2",
            "CFBundleVersion": "34",
        ])
        #expect(info == AppInfo(version: "1.2", build: "34"))
    }

    @Test func missingValuesBecomeQuestionMarks() {
        #expect(AppInfo(infoDictionary: nil) == AppInfo(version: "?", build: "?"))
    }

    @Test func currentReadsTheHostApp() {
        // Tests run inside Loupe.app, so Bundle.main has real values.
        let info = AppInfo.current
        #expect(info.version != "?")
        #expect(info.build != "?")
    }
}
