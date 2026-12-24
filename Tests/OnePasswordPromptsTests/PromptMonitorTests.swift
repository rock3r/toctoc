import Foundation
import Testing

@testable import OnePasswordPrompts

private func line(_ message: String, at date: Date = .now, module: String = "ssh/op-ssh-agent/src/lib.rs:629") -> String
{
    let stamp = date.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true)).replacing("Z", with: "+00:00")
    return "INFO  \(stamp) runtime-worker(ThreadId(6)) [1P:\(module)] \(message)\n"
}
private let waiting = "Notifying user through tray icon that they have a background prompt waiting"
private let timedOut = "ssh authorization prompt timed out"

@Suite struct LogParserTests {
    @Test func readsRealLines() {
        let parser = LogParser()
        guard
            case .waiting(let date) = parser.event(
                in:
                    "INFO  2026-12-24T10:47:25.841+00:00 runtime-worker(ThreadId(6)) [1P:ssh/op-ssh-agent/src/lib.rs:629] Notifying user through tray icon that they have a background prompt waiting"
            )
        else {
            Issue.record("request not found")
            return
        }
        #expect(abs(date.timeIntervalSince1970 - 1_798_109_245.841) < 0.001)
        guard
            case .timedOut = parser.event(
                in:
                    "INFO  2026-12-24T10:48:25.820+00:00 runtime-worker(ThreadId(6)) [1P:ssh/op-ssh-agent/src/lib.rs:405] ssh authorization prompt timed out"
            )
        else {
            Issue.record("time-out not found")
            return
        }
    }

    @Test func ignoresOtherLines() {
        let parser = LogParser()
        #expect(parser.event(in: "") == nil)
        #expect(parser.event(in: Substring(line("SSH Agent has started.").dropLast())) == nil)
        #expect(parser.event(in: Substring(line(waiting, module: "other/src/lib.rs:1").dropLast())) == nil)
    }
}

@Suite(.timeLimit(.minutes(1))) struct PromptMonitorTests {
    let url = FileManager.default.temporaryDirectory.appending(path: "toctoc-\(UUID().uuidString).log")

    private func append(_ text: String) throws {
        let handle = try FileHandle(forWritingTo: url)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
        try handle.close()
    }

    private func kind(_ event: PromptEvent?) -> String {
        switch event {
        case .waiting: "waiting"
        case .timedOut: "timedOut"
        case .logAvailable: "available"
        case .logUnavailable: "unavailable"
        case nil: "end"
        }
    }

    @Test func reportsOnlyRequestsThatStillWaitAtStart() async throws {
        let now = Date.now
        try Data(
            (line(waiting, at: now - 600) + line(waiting, at: now - 70) + line(timedOut, at: now - 10)
                + line(waiting, at: now - 5)).utf8
        ).write(to: url)
        var events = PromptMonitor(logURL: url).events().makeAsyncIterator()
        #expect(kind(await events.next()) == "available")
        guard case .waiting(let date) = await events.next() else {
            Issue.record("no request")
            return
        }
        #expect(abs(date.timeIntervalSince(now - 5)) < 0.01)
        try append(line(timedOut))
        #expect(kind(await events.next()) == "timedOut")
    }

    @Test func joinsALineWrittenInTwoParts() async throws {
        try Data().write(to: url)
        var events = PromptMonitor(logURL: url).events().makeAsyncIterator()
        #expect(kind(await events.next()) == "available")
        let text = line(waiting)
        try append(String(text.prefix(60)))
        try await Task.sleep(for: .milliseconds(100))
        try append(String(text.dropFirst(60)))
        #expect(kind(await events.next()) == "waiting")
    }

    @Test func followsRotationAndMissingFile() async throws {
        try Data().write(to: url)
        var events = PromptMonitor(logURL: url).events().makeAsyncIterator()
        #expect(kind(await events.next()) == "available")
        try FileManager.default.moveItem(at: url, to: url.appendingPathExtension("old"))
        #expect(await events.next() == .logUnavailable(.missing))
        try Data(line(waiting).utf8).write(to: url)
        #expect(kind(await events.next()) == "available")
        #expect(kind(await events.next()) == "waiting")
    }
}
