import AppKit
import OSLog
import OnePasswordPrompts
import ServiceManagement
import SwiftUI

struct Request: Identifiable, Equatable {
    enum Phase: Equatable {
        case waiting, opening, opened, expired
        case blocked(RevealResult)
    }

    let id = UUID()
    let date: Date
    var requester: Requester?
    var phase = Phase.waiting

    var deadline: Date { date.addingTimeInterval(Double(OnePassword.promptLifetime.components.seconds)) }

    var isActive: Bool { phase != .expired && deadline > .now }

    /// "git from Claude, in ~/src/project"
    var summary: String {
        guard let requester else { return "Someone wants to use an SSH key" }
        var text = requester.command
        if let origin = requester.origin, origin != requester.command { text += " from \(origin)" }
        if let folder = requester.workingDirectory?.path(percentEncoded: false), folder != "/" {
            text += ", in \((folder as NSString).abbreviatingWithTildeInPath)"
        }
        return requester.isAmbiguous ? "Probably \(text)" : text
    }
}

@MainActor @Observable
final class AppModel {
    var requests: [Request] = []
    var shown: Request.ID?
    private(set) var logProblem: LogProblem?
    private(set) var controlAllowed = PromptRevealer.isControlAllowed
    private(set) var testMessage: String?
    private(set) var isTesting = false
    var pausedUntil: Date?

    var opensDialog = UserDefaults.standard.object(forKey: "opensDialog") as? Bool ?? true {
        didSet { UserDefaults.standard.set(opensDialog, forKey: "opensDialog") }
    }
    var playsSound = UserDefaults.standard.object(forKey: "playsSound") as? Bool ?? true {
        didSet { UserDefaults.standard.set(playsSound, forKey: "playsSound") }
    }

    @ObservationIgnored private let revealer = PromptRevealer()
    @ObservationIgnored private let finder = RequesterFinder()
    @ObservationIgnored private lazy var banner = BannerController(model: self)
    @ObservationIgnored private lazy var guide = PermissionGuideController(model: self)
    @ObservationIgnored private var hideTask: Task<Void, Never>?
    @ObservationIgnored private let logger = Logger(subsystem: "dev.sebastiano.toctoc", category: "app")

    var shownRequest: Request? { requests.first { $0.id == shown } }
    var activeCount: Int { requests.count { $0.isActive && $0.phase != .opened } }
    var isPaused: Bool { pausedUntil.map { $0 > .now } ?? false }

    func start() {
        Task {
            for await event in PromptMonitor().events() { handle(event) }
        }
        Task {
            while true {
                try? await Task.sleep(for: .seconds(2))
                let allowed = PromptRevealer.isControlAllowed
                if allowed != controlAllowed { controlAllowed = allowed }
            }
        }
    }

    // MARK: Permissions

    func isAllowed(_ permission: Permission) -> Bool {
        switch permission {
        case .log: logProblem != .accessDenied
        case .control: controlAllowed
        }
    }

    func openSettings(for permission: Permission) {
        permission.openSettings()
        guide.show(permission)
    }

    // MARK: Requests

    private func handle(_ event: PromptEvent) {
        switch event {
        case .logAvailable:
            logger.info("log available")
            logProblem = nil
        case .logUnavailable(let problem):
            logger.error("log unavailable: \(String(describing: problem), privacy: .public)")
            logProblem = problem
        case .waiting(let date):
            logger.info("request waiting")
            received(Request(date: date))
        case .timedOut:
            logger.info("request timed out")
            // The log does not say which request ended. They all live equally long, so it is the oldest.
            if let index = requests.lastIndex(where: { $0.phase != .expired && $0.deadline < .now + 5 }) {
                requests[index].phase = .expired
                if requests[index].id == shown { hide(after: 6) }
            }
        }
    }

    private func received(_ request: Request) {
        requests.insert(request, at: 0)
        requests.removeLast(max(0, requests.count - 20))
        let id = request.id

        Task {
            let requester = await finder.find()
            update(id) { $0.requester = requester }
        }
        guard !isPaused else { return }

        show(id)
        if playsSound { NSSound(named: "Submarine")?.play() }
        if opensDialog { open(id) }
    }

    func open(_ id: Request.ID) {
        update(id) { $0.phase = .opening }
        Task {
            let result = await revealer.reveal()
            logger.info("reveal: \(String(describing: result), privacy: .public)")
            guard let request = requests.first(where: { $0.id == id }), request.phase == .opening else { return }
            if result == .opened {
                update(id) { $0.phase = .opened }
                if shown == id { hide(after: 4) }
            } else {
                update(id) { $0.phase = .blocked(result) }
            }
        }
    }

    private func update(_ id: Request.ID, _ change: (inout Request) -> Void) {
        guard let index = requests.firstIndex(where: { $0.id == id }) else { return }
        change(&requests[index])
    }

    private func show(_ id: Request.ID) {
        shown = id
        banner.show()
        // A little longer than the request itself, in case the time-out line never comes.
        hide(after: 70)
    }

    private func hide(after seconds: Double) {
        hideTask?.cancel()
        hideTask = Task {
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled { dismiss() }
        }
    }

    func dismiss() {
        hideTask?.cancel()
        banner.hide()
    }

    // MARK: Open at login

    var opensAtLogin: Bool {
        get {
            access(keyPath: \.opensAtLogin)
            return SMAppService.mainApp.status == .enabled
        }
        set {
            withMutation(keyPath: \.opensAtLogin) {
                do {
                    try newValue ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                } catch {
                    logger.error("login item: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }

    // MARK: Test

    /// Asks 1Password to sign a few random bytes, to cause a real approval. Nothing leaves this Mac.
    func runTest() {
        guard !isTesting else { return }
        isTesting = true
        testMessage = "A test request starts in 2 seconds…"
        Task {
            try? await Task.sleep(for: .seconds(2))
            testMessage = await TestRequest.run()
            isTesting = false
        }
    }
}

enum TestRequest {
    @concurrent static func run() async -> String {
        let socket =
            OnePassword.currentLogURL.path(percentEncoded: false)
            .components(separatedBy: "/Library/Application Support/")[0] + "/t/agent.sock"
        let list = sshAdd(["-L"], socket: socket)
        guard list.status == 0, let key = list.output.split(separator: "\n").first else {
            return "The 1Password SSH agent offers no keys."
        }
        let file = FileManager.default.temporaryDirectory.appending(path: "toctoc-test.pub")
        guard (try? Data("\(key)\n".utf8).write(to: file)) != nil else { return "Could not prepare the test." }
        defer { try? FileManager.default.removeItem(at: file) }
        return sshAdd(["-T", file.path(percentEncoded: false)], socket: socket).status == 0
            ? "Test done: 1Password approved the request."
            : "Test done: the request was refused or it expired."
    }

    private static func sshAdd(_ arguments: [String], socket: String) -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/ssh-add")
        process.arguments = arguments
        process.environment = ["SSH_AUTH_SOCK": socket]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return (-1, "") }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }
}
