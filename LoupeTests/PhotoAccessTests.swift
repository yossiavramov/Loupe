import Photos
import Testing
@testable import Loupe

struct PhotoAccessStatusTests {
    @Test(arguments: [
        (PHAuthorizationStatus.notDetermined, PhotoAccessStatus.notDetermined),
        (.authorized, .full),
        (.limited, .limited),
        (.denied, .denied),
        (.restricted, .restricted),
    ])
    func mapsSystemStatus(system: PHAuthorizationStatus, expected: PhotoAccessStatus) {
        #expect(PhotoAccessStatus(system) == expected)
    }

    @Test func onlyFullAndLimitedCanRead() {
        #expect(PhotoAccessStatus.full.canRead)
        #expect(PhotoAccessStatus.limited.canRead)
        #expect(!PhotoAccessStatus.notDetermined.canRead)
        #expect(!PhotoAccessStatus.denied.canRead)
        #expect(!PhotoAccessStatus.restricted.canRead)
    }
}

/// An authorizer whose status the test changes, like the Settings app would.
nonisolated final class ChangeableAuthorizer: PhotoAuthorizing, @unchecked Sendable {
    var status: PhotoAccessStatus
    var answer: PhotoAccessStatus
    private(set) var requestCount = 0

    init(status: PhotoAccessStatus, answer: PhotoAccessStatus = .full) {
        self.status = status
        self.answer = answer
    }

    func currentStatus() -> PhotoAccessStatus { status }

    func requestAccess() async -> PhotoAccessStatus {
        requestCount += 1
        if status == .notDetermined { status = answer }
        return status
    }
}

@MainActor
struct PhotoAccessModelTests {
    @Test func startsWithTheCurrentStatusWithoutAsking() {
        let authorizer = ChangeableAuthorizer(status: .notDetermined)
        let model = PhotoAccessModel(authorizer: authorizer)
        #expect(model.status == .notDetermined)
        #expect(authorizer.requestCount == 0)
    }

    @Test(arguments: [PhotoAccessStatus.full, .limited, .denied])
    func requestingStoresTheAnswer(answer: PhotoAccessStatus) async {
        let model = PhotoAccessModel(authorizer: ChangeableAuthorizer(status: .notDetermined, answer: answer))
        await model.requestAccess()
        #expect(model.status == answer)
    }

    @Test func refreshPicksUpAChangeInSettings() {
        let authorizer = ChangeableAuthorizer(status: .denied)
        let model = PhotoAccessModel(authorizer: authorizer)
        authorizer.status = .limited
        #expect(model.status == .denied)
        model.refresh()
        #expect(model.status == .limited)
    }
}
