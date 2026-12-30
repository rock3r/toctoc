import OnePasswordPrompts
import SwiftUI

struct MenuView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettingsWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            status
            if model.logProblem == .accessDenied { PermissionCard(permission: .log, open: openSettings) }
            if !model.controlAllowed { PermissionCard(permission: .control, open: openSettings) }
            if let updates = model.updates, let version = updates.waiting {
                UpdateCard(version: version, isReady: updates.isReady) {
                    updates.check()
                    dismiss()
                }
            }
            if !model.history.listed.isEmpty {
                Divider()
                if model.history.listed.count > 5 {
                    // Without a limit, many requests at once push the buttons off the screen.
                    ScrollView { requests }.frame(height: 220)
                } else {
                    requests
                }
            }
            Divider()
            HStack {
                Button(model.isPaused ? "Resume" : "Pause for 1 hour") { model.togglePause() }
                Spacer()
                Button("History…") { show { openWindow(id: HistoryView.windowID) } }
                Button("Settings…") { show { openSettingsWindow() } }
                Button("Quit") { NSApp.terminate(nil) }
            }
            .controlSize(.small)
        }
        .padding(16)
        .frame(width: 360)
        .background(Color.panel)
    }

    private var requests: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(model.history.listed) { request in
                WaitingRow(request: request) {
                    model.open(request.id)
                    dismiss()
                } hide: {
                    model.dismiss(request.id)
                }
            }
        }
    }

    /// A menu bar app is not active, so its windows would open behind the others.
    private func show(_ open: () -> Void) {
        dismiss()
        NSApp.activate(ignoringOtherApps: true)
        open()
    }

    private func openSettings(for permission: Permission) {
        model.openSettings(for: permission)
        dismiss()
    }

    private var status: some View {
        HStack(spacing: 10) {
            Image(systemName: statusSymbol)
                .font(.title2)
                .foregroundStyle(model.logProblem != nil ? .orange : model.isPaused ? .secondary : .green)
            VStack(alignment: .leading, spacing: 2) {
                Text(statusTitle).font(.headline)
                Text(statusDetail)
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var statusSymbol: String {
        if model.logProblem != nil { return "exclamationmark.triangle.fill" }
        return model.isPaused ? "pause.circle.fill" : "checkmark.circle.fill"
    }

    private var statusTitle: String {
        if model.logProblem != nil { return "Not watching 1Password" }
        return model.isPaused ? "Alerts are paused" : "Watching 1Password"
    }

    private var statusDetail: String {
        switch model.logProblem {
        case .missing: return "The 1Password log does not exist. Is 1Password 8 installed and open?"
        case .accessDenied: return "macOS does not let TocToc read the 1Password log."
        case .other(let code): return "TocToc cannot read the 1Password log (error \(code))."
        case nil: break
        }
        guard let end = model.pausedUntil, model.isPaused else {
            return "You get an alert when an SSH request waits."
        }
        return
            "No alerts until \(end.formatted(date: .omitted, time: .shortened)). New requests still go to the history."
    }
}

private struct WaitingRow: View {
    let request: Request
    let open: () -> Void
    let hide: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(request.summary).font(.callout).lineLimit(1).truncationMode(.middle).help(request.summary)
                Text(request.result).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if request.phase != .opened {
                Button("Open", action: open).controlSize(.small)
                Button("Dismiss", systemImage: "xmark.circle.fill", action: hide)
                    .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary)
                    .help("Dismiss. This does not answer the request in 1Password.")
            }
        }
    }
}

private struct UpdateCard: View {
    let version: String
    let isReady: Bool
    let install: () -> Void

    var body: some View {
        HStack {
            Text(isReady ? "TocToc \(version) is ready" : "TocToc \(version) is available").font(.subheadline.bold())
            Spacer()
            Button(isReady ? "Install and Reopen" : "Update…", action: install).controlSize(.small)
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
