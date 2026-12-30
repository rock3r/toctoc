import Foundation
import OSLog
import OnePasswordPrompts

struct Request: Identifiable, Equatable, Codable {
    enum Phase: Equatable, Codable {
        case waiting, opening, opened, expired
        case blocked(RevealResult)
        /// Only for a test. TocToc does not learn the answer to other requests.
        case approved, refused, refusedOrExpired

        /// 1Password gives the same answer for a refusal and for an expired request.
        /// Only a test that took less than the life of a request is surely a refusal.
        static func failedTest(after duration: TimeInterval) -> Phase {
            duration < Double(OnePassword.promptLifetime.components.seconds) ? .refused : .refusedOrExpired
        }
    }

    var id = UUID()
    let date: Date
    var requester: Requester?
    var phase = Phase.waiting
    var isTest = false
    /// The minute of this request is over, or it has a result.
    var isOver = false
    /// The user removed this request from the menu, or closed its alert. It stays in the history.
    var isDismissed = false

    var deadline: Date { date.addingTimeInterval(Double(OnePassword.promptLifetime.components.seconds)) }

    /// "Probably git from Claude, in ~/src/project"
    var summary: String {
        if isTest { return "Test request from TocToc" }
        guard let requester else { return "An app wants to use an SSH key" }
        var text = "\(certainty) \(requester.command)"
        if let origin = requester.origin, origin != requester.command { text += " from \(origin)" }
        if !folder.isEmpty { text += ", in \(folder)" }
        return text
    }

    /// The requester is always a guess. With more than one candidate it is a weaker one.
    private var certainty: String { requester?.isAmbiguous == true ? "Possibly" : "Probably" }

    var command: String { isTest ? "Test request" : requester?.command ?? "Unknown" }
    var app: String {
        if isTest { return "TocToc" }
        guard let requester, let origin = requester.origin else { return "Unknown" }
        return requester.isAmbiguous ? "\(origin) (unsure)" : origin
    }
    var folder: String {
        guard let path = requester?.workingDirectory?.path(percentEncoded: false), path != "/" else { return "" }
        return (path as NSString).abbreviatingWithTildeInPath
    }
    var result: String {
        switch phase {
        case .approved: "Approved"
        case .refused: "Refused"
        case .refusedOrExpired: "Refused or expired"
        case .expired: "Expired"
        case .opened: "Dialog opened"
        case .blocked(let reason) where isOver:
            switch reason {
            case .menuBarHidden: "Not opened: the menu bar was hidden"
            case .menuBarIconMissing: "Not opened: no 1Password icon"
            case .controlNotAllowed: "Not opened: no permission"
            case .notRunning: "Not opened: 1Password was not running"
            case .signatureNotTrusted: "Not opened: 1Password signature not valid"
            case .nothingWaiting, .opened: "Unknown"
            }
        case .waiting, .opening, .blocked: isOver ? "Unknown" : "Waiting"
        }
    }

    func matches(_ search: String) -> Bool {
        let search = search.trimmingCharacters(in: .whitespaces)
        return search.isEmpty
            || [command, app, folder, result].contains { $0.localizedStandardContains(search) }
    }
}

/// The requests of the last seven days, newest first. They stay in one file on this Mac.
@MainActor @Observable
final class History {
    static let lifetime: TimeInterval = 7 * 24 * 60 * 60

    private(set) var requests: [Request] = []
    @ObservationIgnored private let file: URL
    @ObservationIgnored private let logger = Logger(subsystem: "dev.sebastiano.toctoc", category: "history")

    static let defaultFile = URL.applicationSupportDirectory.appending(
        path: "dev.sebastiano.toctoc/history.json")

    init(file: URL = History.defaultFile, now: Date = .now) {
        self.file = file
        load()
        // The monitor reports again what still waits.
        for index in requests.indices { requests[index].isOver = true }
        removeOld(now: now)
    }

    var waiting: [Request] { requests.filter { !$0.isOver } }

    /// The requests in the menu.
    var listed: [Request] { waiting.filter { !$0.isDismissed } }

    /// How many requests need the user. The menu bar shows this number.
    var unopenedCount: Int { listed.count { $0.phase != .opened } }

    func add(_ date: Date) -> Request {
        // TocToc started again while this request waited.
        if let index = requests.firstIndex(where: { $0.date == date && !$0.isTest }) {
            requests[index].isOver = false
            if requests[index].phase != .opened { requests[index].phase = .waiting }
            return requests[index]
        }
        let request = Request(date: date)
        requests.insert(request, at: 0)
        removeOld()
        save()
        return request
    }

    /// A test knows its own answer, so it never waits here.
    func addTest(_ date: Date, _ phase: Request.Phase) {
        var request = Request(date: date)
        (request.phase, request.isTest, request.isOver) = (phase, true, true)
        requests.append(request)
        requests.sort { $0.date > $1.date }
        save()
    }

    func update(_ id: Request.ID, _ change: (inout Request) -> Void) {
        guard let index = requests.firstIndex(where: { $0.id == id }) else { return }
        change(&requests[index])
        save()
    }

    /// The log does not say which request ended, and it also reports dialogs that were never hidden.
    /// Every request lives equally long, so only one that started a minute before can be the one.
    func expire(at date: Date) -> Request.ID? {
        let candidates = requests.filter { $0.phase != .expired && !$0.isTest }
        func distance(_ request: Request) -> TimeInterval { abs(request.deadline.timeIntervalSince(date)) }
        guard let match = candidates.min(by: { distance($0) < distance($1) }), distance(match) < 5 else { return nil }
        update(match.id) {
            $0.phase = .expired
            $0.isOver = true
        }
        return match.id
    }

    /// Keeps the requests that still wait.
    func clear() {
        requests.removeAll { $0.isOver }
        save()
    }

    func removeOld(now: Date = .now) {
        let count = requests.count
        requests.removeAll { $0.date < now.addingTimeInterval(-Self.lifetime) }
        if requests.count != count { save() }
    }

    private func load() {
        guard let data = try? Data(contentsOf: file) else { return }
        do {
            requests = try JSONDecoder().decode([Request].self, from: data)
        } catch {
            logger.error("history not readable: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(), withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
            try JSONEncoder().encode(requests).write(to: file, options: .atomic)
            // It names folders and tools, so other users of this Mac must not read it.
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o600], ofItemAtPath: file.path(percentEncoded: false))
        } catch {
            logger.error("history not saved: \(error.localizedDescription, privacy: .public)")
        }
    }
}
