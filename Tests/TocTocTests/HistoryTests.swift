import Foundation
import OnePasswordPrompts
import Testing

@testable import TocToc

@MainActor struct HistoryTests {
    private let file = FileManager.default.temporaryDirectory.appending(
        path: "toctoc-\(UUID().uuidString)/history.json")

    @Test func aTimeOutEndsTheRequestThatStartedAMinuteBefore() {
        let history = History(file: file)
        let now = Date.now
        let answered = history.add(now - 600)
        let expired = history.add(now - 60)
        let newer = history.add(now - 10)
        #expect(history.expire(at: now) == expired.id)
        #expect(history.requests.map(\.phase) == [.waiting, .expired, .waiting])
        #expect(history.requests.map(\.id) == [newer.id, expired.id, answered.id])
    }

    /// 1Password also logs the time-out of a dialog that it never hid.
    @Test func aTimeOutOfAnotherDialogEndsNothing() {
        let history = History(file: file)
        _ = history.add(.now - 600)
        #expect(history.expire(at: .now) == nil)
        #expect(history.requests[0].phase == .waiting)
    }

    @Test func onlyRequestsThatNeedTheUserCount() {
        let history = History(file: file)
        let ids = (0..<4).map { history.add(.now - Double($0)).id }
        #expect(history.unopenedCount == 4)
        history.update(ids[0]) { $0.phase = .opened }
        history.update(ids[1]) { $0.isDismissed = true }
        history.update(ids[2]) { $0.isOver = true }
        #expect(history.unopenedCount == 1)
        #expect(history.waiting.count == 3)
        #expect(history.listed.map(\.id) == [ids[3], ids[0]])
    }

    @Test func requestsStayForSevenDays() throws {
        let now = Date.now
        do {
            let history = History(file: file)
            let id = history.add(now - 6.9 * 86400).id
            history.update(id) { $0.phase = .blocked(.menuBarHidden) }
        }
        let loaded = History(file: file, now: now)
        #expect(loaded.requests.count == 1 && loaded.requests[0].isOver && loaded.unopenedCount == 0)
        #expect(loaded.requests[0].result == "Not opened: the menu bar was hidden")
        #expect(History(file: file, now: now + 86400).requests.isEmpty)
        #expect(History(file: file, now: now).requests.isEmpty)
        let attributes = try FileManager.default.attributesOfItem(atPath: file.path(percentEncoded: false))
        #expect(attributes[.posixPermissions] as? Int == 0o600)
    }

    /// The monitor reports a waiting request again when TocToc starts.
    @Test func aRequestIsNotListedTwiceAfterARestart() {
        let date = Date.now
        let id = History(file: file).add(date).id
        let loaded = History(file: file)
        #expect(loaded.waiting.isEmpty)
        #expect(loaded.add(date).id == id)
        #expect(loaded.requests.count == 1 && loaded.waiting.count == 1)
    }

    @Test func aRestartDoesNotAskAgainForAnOpenedRequest() {
        let history = History(file: file)
        let request = history.add(.now)
        history.update(request.id) { $0.phase = .opened }
        #expect(History(file: file).add(request.date).phase == .opened)
    }

    /// The log does not say which request is the test, so a result must not change another request.
    @Test func aTestResultChangesNoOtherRequest() {
        let history = History(file: file)
        let now = Date.now
        history.addTest(now - 60, .approved)
        let request = history.add(now - 60)
        #expect(history.requests.count == 2 && history.waiting.map(\.id) == [request.id])
        #expect(history.expire(at: now) == request.id)
        #expect(history.requests.first { $0.isTest }?.result == "Approved")
    }

    @Test func clearKeepsOnlyWhatIsInTheMenu() {
        let history = History(file: file)
        let old = history.add(.now - 100).id
        history.update(old) { $0.isOver = true }
        let dismissed = history.add(.now - 5).id
        history.update(dismissed) { $0.isDismissed = true }
        let waiting = history.add(.now).id
        history.clear()
        #expect(history.requests.map(\.id) == [waiting])
        #expect(History(file: file).requests.map(\.id) == [waiting])
    }

    @Test func theRequesterIsAlwaysShownAsAGuess() {
        var request = Request(date: .now)
        #expect(request.summary == "An app wants to use an SSH key")
        func requester(isAmbiguous: Bool) -> Requester {
            Requester(
                command: "git", origin: "Terminal", originBundleURL: nil, workingDirectory: URL(filePath: "/tmp/site"),
                processIdentifier: 1, isAmbiguous: isAmbiguous)
        }
        request.requester = requester(isAmbiguous: false)
        #expect(request.summary == "Probably git from Terminal, in /tmp/site")
        #expect(request.matches("TERM") && request.matches(" site ") && !request.matches("claude"))
        request.requester = requester(isAmbiguous: true)
        #expect(request.summary == "Possibly git from Terminal, in /tmp/site")
    }

    @Test func aLateRefusalOfATestIsNotCalledExpired() {
        #expect(Request.Phase.failedTest(after: 5) == .refused)
        #expect(Request.Phase.failedTest(after: 60) == .refusedOrExpired)
    }
}
