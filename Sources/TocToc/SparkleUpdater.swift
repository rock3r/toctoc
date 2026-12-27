import Foundation
import Sparkle

/// Updates TocToc from its GitHub releases, with Sparkle. `Info.plist` has the address of the feed
/// and the key that every update must be signed with. Sparkle remembers the two settings.
@MainActor
final class SparkleUpdater: NSObject, Updater {
    var onEvent: (UpdateEvent) -> Void = { _ in }
    private var controller: SPUStandardUpdaterController!

    override init() {
        super.init()
        controller = SPUStandardUpdaterController(
            startingUpdater: true, updaterDelegate: self, userDriverDelegate: self)
    }

    var checksByItself: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set { controller.updater.automaticallyChecksForUpdates = newValue }
    }

    var installsByItself: Bool {
        get { controller.updater.automaticallyDownloadsUpdates }
        set { controller.updater.automaticallyDownloadsUpdates = newValue }
    }

    func check() { controller.checkForUpdates(nil) }
}

extension SparkleUpdater: SPUUpdaterDelegate {
    /// Sparkle installs a version it downloaded by itself when the app quits, which a menu bar app
    /// hardly ever does. So TocToc decides when to install it.
    func updater(
        _: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
        immediateInstallationBlock install: @escaping () -> Void
    ) -> Bool {
        onEvent(.ready(version: item.displayVersionString, install: install))
        return true
    }
}

/// Sparkle's window would open behind other apps when TocToc finds a version by itself. The menu
/// then says so instead, and the window opens when the user asks for it.
///
/// Sparkle calls these on the main thread, but its header does not say so.
extension SparkleUpdater: @preconcurrency SPUStandardUserDriverDelegate {
    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverShouldHandleShowingScheduledUpdate(
        _: SUAppcastItem, andInImmediateFocus immediateFocus: Bool
    ) -> Bool { immediateFocus }

    func standardUserDriverWillHandleShowingUpdate(
        _ handles: Bool, forUpdate update: SUAppcastItem, state _: SPUUserUpdateState
    ) {
        if !handles { onEvent(.found(version: update.displayVersionString)) }
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate _: SUAppcastItem) { onEvent(.seen) }
}
