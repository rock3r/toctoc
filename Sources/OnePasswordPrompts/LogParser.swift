import Foundation

/// Reads the two lines that matter from the 1Password log. Every other line is ignored.
struct LogParser {
    private static let agentModule = "[1P:ssh/op-ssh-agent/"
    private static let waiting = "Notifying user through tray icon that they have a background prompt waiting"
    private static let timedOut = "ssh authorization prompt timed out"

    private let format = Date.ISO8601FormatStyle(includingFractionalSeconds: true)

    func event(in line: Substring) -> PromptEvent? {
        guard line.contains(Self.agentModule) else { return nil }
        let isWaiting = line.hasSuffix(Self.waiting)
        guard isWaiting || line.hasSuffix(Self.timedOut) else { return nil }
        let fields = line.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
        guard fields.count == 3, let date = try? format.parse(String(fields[1])) else { return nil }
        return isWaiting ? .waiting(at: date) : .timedOut(at: date)
    }
}
