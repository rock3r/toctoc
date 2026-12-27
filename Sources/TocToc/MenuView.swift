import OnePasswordPrompts
import SwiftUI

struct MenuView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: 14) {
            status
            if model.logProblem == .accessDenied { PermissionCard(permission: .log, open: openSettings) }
            if !model.controlAllowed { PermissionCard(permission: .control, open: openSettings) }
            if let updates = model.updates, let version = updates.waiting {
                UpdateCard(version: version) {
                    updates.check()
                    dismiss()
                }
            }
            Divider()
            VStack(alignment: .leading, spacing: 8) {
                setting("Open the 1Password dialog for me", isOn: $model.opensDialog)
                setting("Play a sound", isOn: $model.playsSound)
                setting("Open TocToc at login", isOn: $model.opensAtLogin)
                if let updates = model.updates { updateSettings(updates) }
            }
            .toggleStyle(.switch)
            .controlSize(.small)
            Divider()
            recent
            Divider()
            HStack {
                Button("Send a test request") {
                    model.runTest()
                    dismiss()
                }.disabled(model.isTesting)
                Button(model.isPaused ? "Resume" : "Pause for 1 hour") {
                    model.pausedUntil = model.isPaused ? nil : .now + 3600
                }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
            .controlSize(.small)
            HStack(alignment: .firstTextBaseline) {
                if let message = model.testMessage { Text(message) }
                Spacer()
                if let updates = model.updates {
                    Button("Check for updates") {
                        updates.check()
                        dismiss()
                    }
                    .buttonStyle(.link)
                    .fixedSize()
                }
                Text(verbatim: "TocToc \(Self.version)").textSelection(.enabled)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(width: 360)
        .background(Color.panel)
    }

    private static let version = Bundle.main.object(forInfoDictionaryKey: "TocTocVersion") as? String ?? "dev"

    private func openSettings(for permission: Permission) {
        model.openSettings(for: permission)
        dismiss()
    }

    private func setting(_ title: LocalizedStringKey, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) { Text(title).frame(maxWidth: .infinity, alignment: .leading) }
    }

    @ViewBuilder private func updateSettings(_ updates: Updates) -> some View {
        @Bindable var updates = updates
        setting("Check for updates automatically", isOn: $updates.checksByItself)
        setting("Install updates automatically", isOn: $updates.installsByItself)
            .disabled(!updates.checksByItself)
    }

    private var status: some View {
        HStack(spacing: 10) {
            Image(systemName: model.logProblem == nil ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.title2)
                .foregroundStyle(model.logProblem == nil ? .green : .orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(
                    model.isPaused
                        ? "Alerts are paused"
                        : model.logProblem == nil ? "Watching 1Password" : "Not watching 1Password"
                )
                .font(.headline)
                Text(problemText ?? "You will know when an SSH request waits.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var problemText: String? {
        switch model.logProblem {
        case nil: nil
        case .missing: "The 1Password log does not exist. Is 1Password 8 installed and open?"
        case .accessDenied: "macOS does not let TocToc read the 1Password log."
        case .other(let code): "The 1Password log cannot be read (error \(code))."
        }
    }

    @ViewBuilder private var recent: some View {
        if model.requests.isEmpty {
            Text("No requests yet").font(.caption).foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(model.requests.prefix(5)) { request in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(request.summary).font(.callout).lineLimit(1).truncationMode(.middle)
                            Text(label(for: request)).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(request.date, style: .time).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func label(for request: Request) -> String {
        switch request.phase {
        case .expired: "Expired"
        case .opened: "Dialog opened"
        default: request.isActive ? "Waiting" : "Result unknown"
        }
    }
}

private struct UpdateCard: View {
    let version: String
    let install: () -> Void

    var body: some View {
        HStack {
            Text("TocToc \(version) is available").font(.subheadline.bold())
            Spacer()
            Button("Update…", action: install).controlSize(.small)
        }
        .padding(12)
        .background(.tint.opacity(0.12), in: .rect(cornerRadius: 12))
    }
}

private struct PermissionCard: View {
    let permission: Permission
    let open: (Permission) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(permission.title).font(.subheadline.bold())
            Text(permission.reason)
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Show me how…") { open(permission) }.controlSize(.small)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.12), in: .rect(cornerRadius: 12))
    }
}
