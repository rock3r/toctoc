import SwiftUI

@main
enum Launcher {
    @MainActor static func main() {
        if CommandLine.arguments.contains("--version") {
            // The build script uses this to check that the app can load Sparkle.
            print(Bundle.main.object(forInfoDictionaryKey: "TocTocVersion") as? String ?? "dev")
        } else if let output = TestRequest.outputForThisProcess {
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
            if model.history.unopenedCount > 0 { Text("\(model.history.unopenedCount)") }
        }
        .menuBarExtraStyle(.window)

        Window("TocToc History", id: HistoryView.windowID) { HistoryView(history: model.history) }
            .defaultSize(width: 800, height: 460)
            .defaultLaunchBehavior(.suppressed)
            .restorationBehavior(.disabled)

        Settings { SettingsView().environment(model) }
    }

    private var icon: MenuBarIcon {
        if model.logProblem != nil || !model.controlAllowed { return .needsAttention }
        return model.isPaused ? .paused : .normal
    }
}
