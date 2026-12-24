import AppKit
import OnePasswordPrompts
import SwiftUI

/// Shows the next clicks in a small panel beside the System Settings window.
///
/// The panel does not mark the real controls. To find them, TocToc would need permission to
/// control System Settings. The position of a window is public, so the panel can follow it.
@MainActor
final class PermissionGuideController {
    private static let settingsID = "com.apple.systempreferences"

    private unowned let model: AppModel
    private var panel: NSPanel?
    private var followTask: Task<Void, Never>?

    init(model: AppModel) {
        self.model = model
    }

    func show(_ permission: Permission) {
        close()
        let view = NSHostingView(
            rootView: PermissionGuide(permission: permission) { [weak self] in self?.close() }.environment(model))
        let panel = NSPanel(
            contentRect: CGRect(origin: .zero, size: view.fittingSize),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = view
        self.panel = panel
        followTask = Task { [weak self] in await self?.follow(permission) }
    }

    func close() {
        followTask?.cancel()
        followTask = nil
        panel?.orderOut(nil)
        panel = nil
    }

    private func follow(_ permission: Permission) async {
        let start = ContinuousClock.now
        var allowedSince: ContinuousClock.Instant?
        while !Task.isCancelled {
            if model.isAllowed(permission) {
                let since = allowedSince ?? .now
                allowedSince = since
                if .now - since > .seconds(4) { return close() }
            } else {
                allowedSince = nil
            }
            let settings = NSRunningApplication.runningApplications(withBundleIdentifier: Self.settingsID).first
            // System Settings needs some time to open.
            if settings == nil, .now - start > .seconds(15) { return close() }
            place(beside: settings)
            try? await Task.sleep(for: .milliseconds(100))
        }
    }

    /// Hides the panel while another app is in front, so that it covers nothing.
    private func place(beside settings: NSRunningApplication?) {
        guard let panel, let settings, settings.isActive, let window = Self.windowFrame(of: settings),
            let area = (NSScreen.screens.max { $0.frame.overlap(window) < $1.frame.overlap(window) })?.visibleFrame
        else {
            self.panel?.orderOut(nil)
            return
        }
        let size = panel.contentView?.fittingSize ?? panel.frame.size
        var x = window.maxX
        if x + size.width > area.maxX { x = window.minX - size.width }
        // With no space on either side, cover the sidebar and not the list.
        if x < area.minX { x = max(area.minX, window.minX) }
        let y = min(max(window.midY - size.height / 2, area.minY), area.maxY - size.height)
        let frame = CGRect(origin: CGPoint(x: x, y: y), size: size)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
        if !panel.isVisible { panel.orderFrontRegardless() }
    }

    private static func windowFrame(of app: NSRunningApplication) -> CGRect? {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        let windows = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[CFString: Any]] ?? []
        let frames = windows.compactMap { info -> CGRect? in
            guard info[kCGWindowOwnerPID] as? pid_t == app.processIdentifier, info[kCGWindowLayer] as? Int == 0,
                let bounds = info[kCGWindowBounds] as? NSDictionary
            else { return nil }
            return CGRect(dictionaryRepresentation: bounds)
        }
        // A sheet can be a window of its own. The main window is the largest one.
        guard var frame = frames.max(by: { $0.width * $0.height < $1.width * $1.height }),
            let primary = NSScreen.screens.first
        else { return nil }
        // The window list counts from the top of the primary screen. AppKit counts from its bottom.
        frame.origin.y = primary.frame.maxY - frame.maxY
        return frame
    }
}

extension CGRect {
    fileprivate func overlap(_ other: CGRect) -> CGFloat {
        let common = intersection(other)
        return common.isNull ? 0 : common.width * common.height
    }
}

private struct PermissionGuide: View {
    let permission: Permission
    let close: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        PermissionGuideCard(permission: permission, isAllowed: model.isAllowed(permission), close: close)
    }
}

struct PermissionGuideCard: View {
    let permission: Permission
    let isAllowed: Bool
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(isAllowed ? "All set" : permission.title).font(.headline)
                Spacer()
                Button("Close", systemImage: "xmark.circle.fill", action: close)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }
            if isAllowed {
                Label("You can close System Settings.", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                steps
            }
        }
        .padding(16)
        .frame(width: 300)
        .solidGlass(cornerRadius: 22)
        .padding(12)
    }

    @ViewBuilder private var steps: some View {
        switch permission {
        case .log:
            GuideStep(number: 1, title: "Double-click this row", hint: "The list is in alphabetical order.") {
                AppRow(detail: "No access to protected folders")
            }
            GuideStep(number: 2, title: "Turn on this switch") {
                SwitchRow(title: "Data shared by 1Password Updater and affiliated apps")
            }
            GuideStep(number: 3, title: "Click Done")
        case .control:
            if #available(macOS 27.3, *) {
                GuideStep(number: 1, title: "Click + below the list") { AddRow() }
                GuideStep(number: 2, title: "Choose TocToc", hint: "Not there? Click Choose App… and find it.") {
                    RecentlyRequestedMenu()
                }
                GuideStep(
                    number: 3, title: "Click Choose Apps",
                    hint: "Not Override System Protections. TocToc does not need it.")
                GuideStep(number: 4, title: "Click + below No Items") { AddRow(emptyList: true) }
                GuideStep(number: 5, title: "Choose 1Password", hint: "It is in the Applications folder.")
                GuideStep(number: 6, title: "Set 1Password to Always") { AlwaysRow() }
                GuideStep(number: 7, title: "Click Done")
            } else {
                GuideStep(number: 1, title: "Turn on this switch") { SwitchRow(title: "TocToc") }
            }
        }
    }
}

/// One numbered instruction, with a copy of the control to look for.
private struct GuideStep<Sample: View>: View {
    let number: Int
    let title: LocalizedStringKey
    var hint: LocalizedStringKey?
    @ViewBuilder var sample: Sample

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(.caption.bold())
                .frame(width: 20, height: 20)
                // Text on the plain accent color is hard to read when that color is light.
                .background(.tint.opacity(0.3), in: .circle)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.callout.weight(.medium))
                sample
                if let hint { Text(hint).font(.caption).foregroundStyle(.secondary) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

extension GuideStep where Sample == EmptyView {
    init(number: Int, title: LocalizedStringKey, hint: LocalizedStringKey? = nil) {
        self.init(number: number, title: title, hint: hint) { EmptyView() }
    }
}

private struct AppRow: View {
    let detail: LocalizedStringKey

    var body: some View {
        HStack(spacing: 8) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 24, height: 24)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: "TocToc.app").font(.callout)
                Text(detail).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "cursorarrow.click.2").foregroundStyle(.tint).accessibilityHidden(true)
        }
        .modifier(SampleControl())
    }
}

private struct SwitchRow: View {
    let title: LocalizedStringKey
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 8) {
            Text(title).font(.caption).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if reduceMotion {
                track(isOn: true)
            } else {
                PhaseAnimator([false, true]) { isOn in
                    track(isOn: isOn)
                } animation: { isOn in
                    .smooth(duration: 0.35).delay(isOn ? 0.7 : 1.6)
                }
            }
        }
        .modifier(SampleControl())
    }

    /// A real switch looks gray here, because the panel is never the active window.
    private func track(isOn: Bool) -> some View {
        Capsule()
            .fill(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.gray.opacity(0.4)))
            .frame(width: 34, height: 18)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Capsule().fill(.white).frame(width: 20, height: 14).padding(2)
            }
    }
}

private struct AddRow: View {
    var emptyList = false

    var body: some View {
        VStack(spacing: 6) {
            if emptyList { Text("No Items").font(.callout).foregroundStyle(.secondary) }
            HStack(spacing: 10) {
                Image(systemName: "plus")
                    .foregroundStyle(.tint)
                    .frame(width: 22, height: 22)
                    .overlay { RoundedRectangle(cornerRadius: 6).stroke(.tint, lineWidth: 2) }
                Image(systemName: "minus").foregroundStyle(.tertiary)
                Spacer()
            }
            .accessibilityHidden(true)
        }
        .modifier(SampleControl())
        // The title of the step already says "+".
        .accessibilityHidden(!emptyList)
    }
}

/// The menu of the + button. TocToc is in it because it asked for the permission.
private struct RecentlyRequestedMenu: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Recently Requested").font(.caption.bold()).foregroundStyle(.secondary)
            HStack(spacing: 8) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 20, height: 20)
                Text(verbatim: "TocToc.app").font(.callout)
                Spacer(minLength: 0)
                Image(systemName: "cursorarrow.click").foregroundStyle(.tint).accessibilityHidden(true)
            }
        }
        .modifier(SampleControl())
    }
}

private struct AlwaysRow: View {
    var body: some View {
        HStack(spacing: 8) {
            if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: OnePassword.bundleIdentifier) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false)))
                    .resizable().frame(width: 24, height: 24)
            }
            Text(verbatim: "1Password.app").font(.callout)
            Spacer(minLength: 0)
            Text("Always").font(.callout)
            Image(systemName: "chevron.up.chevron.down").font(.caption.bold()).foregroundStyle(.tint)
                .accessibilityHidden(true)
        }
        .modifier(SampleControl())
    }
}

/// The look of a control in System Settings. It takes no clicks, but VoiceOver reads its label,
/// because the label tells which control to use.
private struct SampleControl: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(8)
            .background(.background, in: .rect(cornerRadius: 10))
            .overlay { RoundedRectangle(cornerRadius: 10).stroke(.tint, lineWidth: 2) }
            .allowsHitTesting(false)
            .accessibilityElement(children: .combine)
    }
}
