import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") { GeneralSettings() }
            if let updates = model.updates {
                Tab("Updates", systemImage: "arrow.down.circle") { UpdateSettings(updates: updates) }
            }
            Tab("About", systemImage: "info.circle") { AboutView() }
        }
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct GeneralSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Form {
            Section {
                Toggle("Open the 1Password dialog for me", isOn: $model.opensDialog)
                Toggle("Play a sound", isOn: $model.playsSound)
                Toggle("Open TocToc at login", isOn: $model.opensAtLogin)
            }
            Section {
                LabeledContent {
                    Button("Send a test request") { model.runTest() }.disabled(model.isTesting)
                } label: {
                    Text("Check the setup")
                    Text(model.testMessage ?? "1Password asks you to approve a real request. Nothing leaves your Mac.")
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct UpdateSettings: View {
    @Bindable var updates: Updates

    var body: some View {
        Form {
            Section {
                Toggle("Check for updates automatically", isOn: $updates.checksByItself)
                Toggle(isOn: $updates.installsByItself) {
                    Text("Install updates automatically")
                    Text("TocToc then closes and opens again by itself.")
                }
                .disabled(!updates.checksByItself)
            }
            Section {
                LabeledContent {
                    Button(updates.isReady ? "Install and Reopen" : "Check for Updates…") { updates.check() }
                } label: {
                    Text(verbatim: "TocToc \(AppInfo.version)")
                    if let version = updates.waiting {
                        Text(
                            updates.isReady
                                ? "Version \(version) is ready to install" : "Version \(version) is available")
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct AboutView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 96, height: 96)
                .accessibilityHidden(true)
            VStack(spacing: 4) {
                Text(verbatim: "TocToc").font(.title.bold())
                Text("Version \(AppInfo.version)").foregroundStyle(.secondary).textSelection(.enabled)
            }
            Text("Shows when 1Password waits for an SSH approval.")
            HStack(spacing: 16) {
                Link("User guide", destination: AppInfo.page("blob/main/docs/USER_GUIDE.md"))
                Link("What’s new", destination: AppInfo.page("releases"))
                Link("Report a problem", destination: AppInfo.page("issues"))
            }
            Text("\(AppInfo.copyright)\nNot made or approved by AgileBits, the company behind 1Password.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }
}

enum AppInfo {
    static let version = Bundle.main.object(forInfoDictionaryKey: "TocTocVersion") as? String ?? "dev"
    static let copyright = Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String ?? ""

    static func page(_ path: String) -> URL { URL(string: "https://github.com/rock3r/toctoc/\(path)")! }
}
