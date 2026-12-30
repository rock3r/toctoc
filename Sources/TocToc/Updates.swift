import Foundation
import Observation

/// Looks for new versions of TocToc and installs them.
@MainActor
protocol Updater: AnyObject {
    var onEvent: (UpdateEvent) -> Void { get set }
    var checksByItself: Bool { get set }
    var installsByItself: Bool { get set }
    /// The user asked: looks now, and shows what it finds.
    func check()
}

enum UpdateEvent {
    /// Found while the user was doing something else, so nothing is on screen yet.
    case found(version: String)
    /// The user saw the new version.
    case seen
    /// Downloaded because the user lets TocToc install updates by itself. `install` opens TocToc again.
    case ready(version: String, install: () -> Void)
    /// The update cycle is over, so nothing waits any more. An `install` from before does nothing now.
    case ended
    /// The user changed a setting in the window of the updater.
    case settingsChanged
}

/// What the menu shows about new versions of TocToc.
@MainActor @Observable
final class Updates {
    /// The new version that waits for the user.
    private(set) var waiting: String?

    /// The new version is downloaded. `check()` then installs it at once and opens TocToc again.
    var isReady: Bool { install != nil }

    var checksByItself: Bool {
        didSet {
            if updater.checksByItself != checksByItself { updater.checksByItself = checksByItself }
        }
    }
    var installsByItself: Bool {
        didSet {
            if updater.installsByItself != installsByItself { updater.installsByItself = installsByItself }
            installWhenIdle()
        }
    }

    /// An update opens TocToc again, which must not hide a request or end a pause.
    @ObservationIgnored var isBusy: () -> Bool = { false }

    @ObservationIgnored private let updater: any Updater
    @ObservationIgnored private let retryInterval: Duration
    private var install: (() -> Void)?
    @ObservationIgnored private var installTask: Task<Void, Never>?

    init(updater: any Updater, retryInterval: Duration = .seconds(30)) {
        self.updater = updater
        self.retryInterval = retryInterval
        checksByItself = updater.checksByItself
        installsByItself = updater.installsByItself
        updater.onEvent = { [weak self] in self?.follow($0) }
    }

    /// The user asked for the update, or for a check when there is none.
    func check() {
        if let install { install() } else { updater.check() }
    }

    private func follow(_ event: UpdateEvent) {
        switch event {
        case .found(let version): waiting = version
        case .seen: waiting = nil
        case .ready(let version, let install):
            waiting = version
            self.install = install
            installWhenIdle()
        case .ended:
            waiting = nil
            install = nil
            installTask?.cancel()
        case .settingsChanged:
            if checksByItself != updater.checksByItself { checksByItself = updater.checksByItself }
            if installsByItself != updater.installsByItself { installsByItself = updater.installsByItself }
        }
    }

    /// Starts again each time the setting changes, so there is never more than one wait. When the
    /// setting is off, the menu still offers the update.
    private func installWhenIdle() {
        installTask?.cancel()
        guard installsByItself, let install else { return }
        installTask = Task {
            while !Task.isCancelled {
                if !isBusy() { return install() }
                try? await Task.sleep(for: retryInterval)
            }
        }
    }

    /// Only a build with the public key can tell a real update from a forged one. A development
    /// build never updates itself, because the update would replace what a developer just built.
    static func canUpdate(publicKey: String?, version: String?) -> Bool {
        guard let publicKey, !publicKey.isEmpty, let version else { return false }
        return !version.hasSuffix("-dev")
    }

    /// Nil when this build does not update itself.
    static func live() -> Updates? {
        let info = Bundle.main.infoDictionary ?? [:]
        let canUpdate = canUpdate(
            publicKey: info["SUPublicEDKey"] as? String, version: info["TocTocVersion"] as? String)
        return canUpdate ? Updates(updater: SparkleUpdater()) : nil
    }
}
