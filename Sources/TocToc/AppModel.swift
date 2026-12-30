import AppKit
import OSLog
import OnePasswordPrompts
import ServiceManagement
import SwiftUI

@MainActor @Observable
final class AppModel {
    let history: History
    var shown: Request.ID?
    private(set) var logProblem: LogProblem?
    private(set) var controlAllowed = PromptRevealer.isControlAllowed
    private(set) var testMessage: String?
    private(set) var isTesting = false
    private(set) var pausedUntil: Date?

    var opensDialog = UserDefaults.standard.object(forKey: "opensDialog") as? Bool ?? true {
        didSet { UserDefaults.standard.set(opensDialog, forKey: "opensDialog") }
    }
    var playsSound = UserDefaults.standard.object(forKey: "playsSound") as? Bool ?? true {
        didSet { UserDefaults.standard.set(playsSound, forKey: "playsSound") }
    }

    /// Nil when this build does not update itself.
    @ObservationIgnored let updates: Updates?
    @ObservationIgnored private let revealer = PromptRevealer()
    @ObservationIgnored private let finder = RequesterFinder()
    @ObservationIgnored private lazy var banner = BannerController(model: self)
    @ObservationIgnored private lazy var guide = PermissionGuideController(model: self)
    @ObservationIgnored private var hideTask: Task<Void, Never>?
    @ObservationIgnored private var pauseTask: Task<Void, Never>?
    @ObservationIgnored private var testRequest: Request.ID?
    @ObservationIgnored private let logger = Logger(subsystem: "dev.sebastiano.toctoc", category: "app")

    var shownRequest: Request? { history.requests.first { $0.id == shown } }
    var isPaused: Bool { pausedUntil.map { $0 > .now } ?? false }

    init(updates: Updates? = .live(), history: History = History()) {
        self.updates = updates
        self.history = history
    }

    func start() {
        updates?.isBusy = { [weak self] in
            guard let self else { return false }
            return isPaused || isTesting || !history.waiting.isEmpty
        }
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
        Task {
            while true {
                try? await Task.sleep(for: .seconds(3600))
                history.removeOld()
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
            logger.notice("log available")
            logProblem = nil
        case .logUnavailable(let problem):
            logger.error("log unavailable: \(String(describing: problem), privacy: .public)")
            logProblem = problem
        case .waiting(let date):
            logger.notice("request waiting since \(date, privacy: .public)")
            received(history.add(date))
        case .timedOut(let date):
            let id = history.expire(at: date)
            logger.notice("request timed out, known: \(id != nil, privacy: .public)")
            if id != nil, id == shown { hide(after: 6) }
        }
    }

    private func received(_ request: Request) {
        let id = request.id
        Task {
            let requester = await finder.find()
            // Only a request that surely comes from TocToc may have this label. People trust it.
            let isTest =
                isTesting && testRequest == nil && requester?.isAmbiguous == false
                && requester?.originBundleURL?.standardizedFileURL == Bundle.main.bundleURL.standardizedFileURL
            if isTest { testRequest = id }
            history.update(id) { ($0.requester, $0.isTest) = (requester, isTest) }
        }
        Task {
            // 1Password logs no answer. Without this, an answered request would seem to wait forever.
            try? await Task.sleep(for: .seconds(max(0, request.deadline.timeIntervalSinceNow) + 1))
            history.update(id) { $0.isOver = true }
            // An expired request stays on screen a little longer, to say so.
            if shown == id, shownRequest?.phase != .expired { hideBanner() }
        }
        guard !isPaused else { return }

        show(id)
        if playsSound { NSSound(named: "Submarine")?.play() }
        if opensDialog { open(id) }
    }

    func open(_ id: Request.ID) {
        history.update(id) { $0.phase = .opening }
        Task {
            while let request = history.requests.first(where: { $0.id == id }), !request.isOver {
                let result = await revealer.reveal()
                guard let phase = history.requests.first(where: { $0.id == id })?.phase else { return }
                let isRetry = phase == .blocked(.menuBarHidden) || phase == .blocked(.menuBarIconMissing)
                guard phase == .opening || isRetry else { return }
                let next = result == .opened ? Request.Phase.opened : .blocked(result)
                if next != phase {
                    logger.notice("reveal: \(result.rawValue, privacy: .public)")
                    history.update(id) { $0.phase = next }
                }
                if result == .opened, shown == id { hide(after: 4) }
                // The icon can come back while the request waits, for example at the end of a video.
                guard result == .menuBarHidden || result == .menuBarIconMissing else { return }
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    /// Hides the alert and the number in the menu bar. The request itself still waits in 1Password.
    func dismiss(_ id: Request.ID) {
        history.update(id) { $0.isDismissed = true }
        if shown == id { hideBanner() }
    }

    func togglePause() {
        pauseTask?.cancel()
        guard !isPaused else {
            pausedUntil = nil
            return
        }
        pausedUntil = .now + 3600
        pauseTask = Task {
            try? await Task.sleep(for: .seconds(3600))
            if !Task.isCancelled { pausedUntil = nil }
        }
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
            if !Task.isCancelled { hideBanner() }
        }
    }

    private func hideBanner() {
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
        testRequest = nil
        testMessage = "Answer the test request in 1Password."
        Task {
            let answer = await TestRequest.run()
            let id = testRequest
            isTesting = false
            testMessage =
                switch answer {
                case .success where id == nil:
                    "The test worked, but 1Password showed the dialog itself, so there was no alert."
                case .success: "The test worked. You approved the request."
                case .failure(let problem): problem.message
                }
            guard let id else { return }
            switch answer {
            case .success: history.update(id) { ($0.phase, $0.isOver) = (.approved, true) }
            case .failure(.refused):
                // 1Password writes the time-out to its log at about the same time.
                history.update(id) {
                    if $0.phase != .expired { $0.phase = $0.deadline.timeIntervalSinceNow < 2 ? .expired : .refused }
                    $0.isOver = true
                }
            case .failure: break
            }
        }
    }
}
