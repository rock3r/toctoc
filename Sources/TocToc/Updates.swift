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
}

/// What the menu shows about new versions of TocToc.
@MainActor @Observable
final class Updates {
    /// The new version that waits for the user.
    private(set) var waiting: String?

    var checksByItself: Bool {
        didSet { updater.checksByItself = checksByItself }
    }
    var installsByItself: Bool {
        didSet { updater.installsByItself = installsByItself }
    }

    /// An update opens TocToc again, which must not hide a request or end a pause.
    @ObservationIgnored var isBusy: () -> Bool = { false }

    @ObservationIgnored private let updater: any Updater
    @ObservationIgnored private let retryInterval: Duration
    @ObservationIgnored private var install: (() -> Void)?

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
            Task { await installWhenIdle() }
        }
    }

    private func installWhenIdle() async {
        while isBusy() { try? await Task.sleep(for: retryInterval) }
        // The user can change the setting during the wait. The menu then still offers the update.
        if installsByItself { install?() }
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
