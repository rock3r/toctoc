import Testing

@testable import TocToc

@MainActor struct UpdatesTests {
    private final class FakeUpdater: Updater {
        var onEvent: (UpdateEvent) -> Void = { _ in }
        var checksByItself = true
        var installsByItself = false
        var checks = 0
        func check() { checks += 1 }
    }

    private let updater = FakeUpdater()

    @Test func aFoundVersionWaitsUntilTheUserSeesIt() {
        let updates = Updates(updater: updater)
        updater.onEvent(.found(version: "1.2.0"))
        #expect(updates.waiting == "1.2.0")
        updates.check()
        #expect(updater.checks == 1)
        updater.onEvent(.seen)
        #expect(updates.waiting == nil)
    }

    @Test func theSettingsReachTheUpdater() {
        let updates = Updates(updater: updater)
        #expect(updates.checksByItself && !updates.installsByItself)
        updates.checksByItself = false
        updates.installsByItself = true
        #expect(!updater.checksByItself && updater.installsByItself)
    }

    @Test func anAutomaticInstallWaitsForAQuietMoment() async {
        updater.installsByItself = true
        let updates = Updates(updater: updater, retryInterval: .milliseconds(1))
        var checksLeft = 3
        updates.isBusy = {
            checksLeft -= 1
            return checksLeft > 0
        }
        await withCheckedContinuation { done in
            updater.onEvent(.ready(version: "1.2.0") { done.resume() })
        }
        #expect(checksLeft == 0)
    }

    @Test func turningTheSettingOffStopsAWaitingInstall() async throws {
        updater.installsByItself = true
        let updates = Updates(updater: updater, retryInterval: .milliseconds(1))
        var installs = 0
        updater.onEvent(.ready(version: "1.2.0") { installs += 1 })
        updates.installsByItself = false
        try await Task.sleep(for: .milliseconds(50))
        #expect(installs == 0)
        #expect(updates.waiting == "1.2.0" && updates.isReady)
        updates.check()
        #expect(installs == 1 && updater.checks == 0)
    }

    @Test func turningTheSettingOnAgainInstallsOnce() async throws {
        updater.installsByItself = true
        let updates = Updates(updater: updater, retryInterval: .milliseconds(1))
        var busy = true
        var installs = 0
        updates.isBusy = { busy }
        updater.onEvent(.ready(version: "1.2.0") { installs += 1 })
        try await Task.sleep(for: .milliseconds(10))
        updates.installsByItself = false
        updates.installsByItself = true
        busy = false
        try await Task.sleep(for: .milliseconds(50))
        #expect(installs == 1)
    }

    @Test func aFailedInstallLetsTheUserCheckAgain() async throws {
        updater.installsByItself = true
        let updates = Updates(updater: updater, retryInterval: .milliseconds(1))
        var busy = true
        var installs = 0
        updates.isBusy = { busy }
        updater.onEvent(.ready(version: "1.2.0") { installs += 1 })
        updater.onEvent(.ended)
        busy = false
        try await Task.sleep(for: .milliseconds(50))
        #expect(updates.waiting == nil)
        updates.check()
        #expect(installs == 0 && updater.checks == 1)
    }

    @Test func aSettingChangedInTheUpdaterWindowReachesTheMenu() async {
        let updates = Updates(updater: updater)
        updater.checksByItself = false
        updater.installsByItself = true
        updater.onEvent(.settingsChanged)
        #expect(!updates.checksByItself && updates.installsByItself)
        await withCheckedContinuation { done in
            updater.onEvent(.ready(version: "1.2.0") { done.resume() })
        }
    }

    @Test(
        arguments: [
            (nil, "1.0.0", false), ("", "1.0.0", false), ("key", nil, false),
            ("key", "0.0.0-dev", false), ("key", "1.0.0", true), ("key", "1.0.0-rc.1", true),
        ] as [(String?, String?, Bool)])
    func onlyAReleaseWithAKeyUpdatesItself(key: String?, version: String?, expected: Bool) {
        #expect(Updates.canUpdate(publicKey: key, version: version) == expected)
    }
}
