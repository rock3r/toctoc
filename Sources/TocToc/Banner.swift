import AppKit
import OnePasswordPrompts
import SwiftUI

/// A floating panel at the top of the screen. It never takes the keyboard from the current app.
@MainActor
final class BannerController {
    private let panel: NSPanel
    static let size = CGSize(width: 480, height: 132)

    init(model: AppModel) {
        panel = NSPanel(
            contentRect: CGRect(origin: .zero, size: Self.size),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = NSHostingView(rootView: BannerView().environment(model))
    }

    func show() {
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        panel.setFrame(
            CGRect(
                x: area.midX - Self.size.width / 2, y: area.maxY - Self.size.height,
                width: Self.size.width, height: Self.size.height), display: true)
        if !panel.isVisible { panel.alphaValue = 0 }
        panel.orderFrontRegardless()
        fade(to: 1)
    }

    func hide() {
        fade(to: 0) { [panel] in if panel.alphaValue == 0 { panel.orderOut(nil) } }
    }

    private func fade(to alpha: CGFloat, then: @escaping @MainActor () -> Void = {}) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.22
            panel.animator().alphaValue = alpha
        } completionHandler: {
            MainActor.assumeIsolated(then)
        }
    }
}

struct BannerView: View {
    @Environment(AppModel.self) private var model
    @State private var hovering = false

    var body: some View {
        ZStack {
            if let request = model.shownRequest {
                HStack(spacing: 14) {
                    CountdownIcon(request: request)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title(for: request)).font(.headline)
                        Text(detail(for: request))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(3)
                            .truncationMode(.middle)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    action(for: request)
                }
                .padding(.leading, 14)
                .padding(.trailing, 18)
                .padding(.vertical, 14)
                .frame(width: 440)
                .solidGlass(cornerRadius: 26)
                .overlay(alignment: .topLeading) {
                    Button("Hide alert", systemImage: "xmark.circle.fill") { model.dismiss(request.id) }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                        .opacity(hovering ? 1 : 0)
                        .offset(x: -4, y: -4)
                }
                .onHover { hovering = $0 }
                .animation(.smooth(duration: 0.25), value: request.phase)
            }
        }
        .frame(width: BannerController.size.width, height: BannerController.size.height)
    }

    private func title(for request: Request) -> String {
        switch request.phase {
        case .expired: "The request expired"
        case .opened: "Check the 1Password dialog"
        case .approved, .refused, .refusedOrExpired: "The test request is answered"
        case .blocked(.menuBarHidden): "1Password is waiting for you"
        case .blocked: "TocToc could not open the dialog"
        default: "1Password is waiting for you"
        }
    }

    private func detail(for request: Request) -> String {
        switch request.phase {
        case .blocked(.controlNotAllowed):
            "macOS does not allow it yet. For this request, click the 1Password icon in the menu bar."
        case .blocked(.menuBarHidden):
            "The menu bar is hidden. Move the pointer to the top of the screen, and TocToc opens the dialog."
        case .blocked(.menuBarIconMissing):
            "The 1Password icon is not in the menu bar. Turn it on in 1Password, or in System Settings > Menu Bar."
        case .blocked(.nothingWaiting): "The 1Password menu has no waiting request. You may have answered it already."
        case .blocked(.notRunning): "1Password is not running."
        case .blocked(.signatureNotTrusted):
            "The running 1Password app is not signed by 1Password, so TocToc did not touch it."
        default: request.summary
        }
    }

    @ViewBuilder private func action(for request: Request) -> some View {
        switch request.phase {
        case .waiting:
            Button("Open") { model.open(request.id) }.buttonStyle(AlertButtonStyle(isProminent: true))
        case .opening:
            ProgressView().controlSize(.small)
        case .blocked(.controlNotAllowed):
            Button("Show me how…") { model.openSettings(for: .control) }.buttonStyle(
                AlertButtonStyle(isProminent: true))
        case .blocked(.menuBarHidden):
            // TocToc tries again by itself.
            EmptyView()
        case .blocked:
            Button("Try again") { model.open(request.id) }.buttonStyle(AlertButtonStyle())
        case .opened, .expired, .approved, .refused, .refusedOrExpired:
            EmptyView()
        }
    }
}

/// The alert is never the active window, and macOS then draws its own buttons as if they were disabled.
private struct AlertButtonStyle: ButtonStyle {
    var isProminent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .fontWeight(.medium)
            .fixedSize()
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(isProminent ? AnyShapeStyle(.tint.opacity(0.3)) : AnyShapeStyle(.quaternary), in: .capsule)
            .contentShape(.capsule)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// The app that asked, inside a ring that empties as the request gets close to its end.
private struct CountdownIcon: View {
    let request: Request

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { context in
            let total = request.deadline.timeIntervalSince(request.date)
            let left = request.phase == .expired ? 0 : max(0, request.deadline.timeIntervalSince(context.date) / total)
            ZStack {
                Circle().stroke(.quaternary, lineWidth: 4)
                Circle()
                    .trim(from: 0, to: left)
                    .stroke(left < 0.25 ? Color.orange : .accentColor, style: .init(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.5), value: left)
                icon
            }
            .frame(width: 56, height: 56)
            .accessibilityElement()
            .accessibilityLabel(Text("\(Duration.seconds(Int(left * total)), format: .units(width: .wide)) left"))
        }
    }

    @ViewBuilder private var icon: some View {
        if let url = request.requester?.originBundleURL {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false)))
                .resizable().frame(width: 36, height: 36)
        } else {
            Image(systemName: "key.fill").font(.title2).foregroundStyle(.tint)
        }
    }
}
