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
            Image(systemName: symbol)
            if model.activeCount > 0 { Text("\(model.activeCount)") }
        }
        .menuBarExtraStyle(.window)
    }

    private var symbol: String {
        if model.logProblem != nil || !model.controlAllowed { return "exclamationmark.lock" }
        if model.isPaused { return "bell.slash" }
        return model.activeCount > 0 ? "bell.and.waves.left.and.right.fill" : "bell.badge.shield.half.filled"
    }
}
