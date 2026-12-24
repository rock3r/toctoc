import OnePasswordPrompts
import SwiftUI

@main
struct TocTocApp: App {
    @State private var model: AppModel

    init() {
        let model = AppModel()
        model.start()
        _model = State(initialValue: model)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuView().environment(model)
        } label: {
            Image(systemName: symbol.rawValue)
            if model.activeCount > 0 { Text("\(model.activeCount)") }
        }
        .menuBarExtraStyle(.window)
    }

    private var symbol: MenuBarSymbol {
        if model.logProblem != nil || !model.controlAllowed { return .needsAttention }
        if model.isPaused { return .paused }
        return model.activeCount > 0 ? .waiting : .idle
    }
}

/// macOS shows nothing at all for a symbol name that does not exist, so a test checks each name.
enum MenuBarSymbol: String, CaseIterable {
    case idle = "bell"
    case waiting = "bell.and.waves.left.and.right.fill"
    case paused = "bell.slash"
    case needsAttention = "exclamationmark.lock"
}
