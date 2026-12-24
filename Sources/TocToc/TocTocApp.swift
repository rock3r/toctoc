import SwiftUI

@main
enum Launcher {
    @MainActor static func main() {
        if let output = TestRequest.outputForThisProcess {
            TestRequest.runAndExit(writingTo: output)
        } else {
            TocTocApp.main()
        }
    }
}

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
            Image(nsImage: icon.image).accessibilityLabel("TocToc")
            if model.activeCount > 0 { Text("\(model.activeCount)") }
        }
        .menuBarExtraStyle(.window)
    }

    private var icon: MenuBarIcon {
        if model.logProblem != nil || !model.controlAllowed { return .needsAttention }
        return model.isPaused ? .paused : .normal
    }
}
