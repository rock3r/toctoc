import AppKit
import ApplicationServices
import Security

public enum RevealResult: Sendable, Equatable {
    /// The menu entry was pressed, so 1Password should now show its dialog.
    case opened
    /// macOS does not let this app control 1Password.
    case controlNotAllowed
    case notRunning
    /// The running app is not signed by 1Password, so nothing was pressed.
    case signatureNotTrusted
    /// 1Password has no menu bar icon. "Keep 1Password in the menu bar" is probably off.
    case menuBarIconMissing
    /// The menu has no waiting request. It was answered, it expired, or 1Password changed its menu.
    case nothingWaiting
}

/// Opens the approval dialog that 1Password is holding back.
///
/// It presses "SSH request waiting" in the 1Password menu, as a person would. It never answers
/// the dialog: approval stays between the user and 1Password.
public actor PromptRevealer {
    public init() {}

    /// Whether macOS lets this app control 1Password.
    ///
    /// Since macOS 27.3 the user can allow control of single apps. `AXIsProcessTrusted` is then true as
    /// soon as any app is allowed, so this asks about 1Password only.
    public nonisolated static var isControlAllowed: Bool { checkControl(prompt: false) }

    /// Tells macOS that this app wants to control 1Password.
    ///
    /// Before macOS 27.3 this shows a message that leads to System Settings. Since macOS 27.3 it can show
    /// nothing at all, so also send the user to Privacy & Security > System & App Protection Override.
    public nonisolated static func requestControl() { _ = checkControl(prompt: true) }

    private nonisolated static func checkControl(prompt: Bool) -> Bool {
        var options: [String: Any] = ["AXTrustedCheckOptionPrompt": prompt]
        if #available(macOS 27.3, *) {
            // The value of kAXTrustedCheckOptionTargetBundleIdentifier. SDKs before 27.3 do not have the constant.
            options["AXTrustedCheckOptionTargetBundleIdentifier"] = OnePassword.bundleIdentifier
        }
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    public func reveal() async -> RevealResult {
        guard Self.isControlAllowed else {
            // The user chose "Ask First" for 1Password, or allowed other apps only. macOS can ask now.
            if AXIsProcessTrusted() { Self.requestControl() }
            return .controlNotAllowed
        }
        guard
            let app = NSRunningApplication.runningApplications(
                withBundleIdentifier: OnePassword.bundleIdentifier
            ).first
        else { return .notRunning }
        guard Self.isSignedBy1Password(app.processIdentifier) else { return .signatureNotTrusted }

        let root = Element(AXUIElementCreateApplication(app.processIdentifier))
        root.setTimeout(1)
        guard let icon = root.element("AXExtrasMenuBar")?.children.first else { return .menuBarIconMissing }

        // The log line can come just before the menu changes, so allow a second try.
        for attempt in 0..<2 {
            if attempt > 0 { try? await Task.sleep(for: .milliseconds(400)) }
            if await pressWaitingEntry(below: icon, root: root) { return .opened }
        }
        return .nothingWaiting
    }

    /// A process ID or a bundle identifier alone does not prove which app is running.
    private static func isSignedBy1Password(_ pid: pid_t) -> Bool {
        var code: SecCode?
        var requirement: SecRequirement?
        guard
            SecCodeCopyGuestWithAttributes(nil, [kSecGuestAttributePid: pid] as CFDictionary, [], &code)
                == errSecSuccess,
            SecRequirementCreateWithString(OnePassword.codeRequirement as CFString, [], &requirement) == errSecSuccess,
            let code, let requirement
        else { return false }
        return SecCodeCheckValidity(code, [], requirement) == errSecSuccess
    }

    private func pressWaitingEntry(below icon: Element, root: Element) async -> Bool {
        // With some 1Password settings the menu can be read while it is closed.
        if let entry = waitingEntry(below: icon) { return entry.press() }

        // An open menu keeps the app busy, so this call often ends with a time-out. That is expected.
        icon.setTimeout(0.25)
        _ = icon.press()
        if let entry = await waitForEntry(below: icon, root: root) { return entry.press() }

        // Some menu bar icons ignore the Accessibility press and only react to the mouse.
        if openMenu(below: icon, root: root) == nil, click(icon),
            let entry = await waitForEntry(below: icon, root: root)
        {
            return entry.press()
        }

        openMenu(below: icon, root: root)?.perform(kAXCancelAction)
        return false
    }

    private func waitForEntry(below icon: Element, root: Element) async -> Element? {
        for _ in 0..<8 {
            try? await Task.sleep(for: .milliseconds(60))
            if let entry = waitingEntry(below: icon) ?? waitingEntry(below: root) { return entry }
        }
        return nil
    }

    private func openMenu(below icon: Element, root: Element) -> Element? {
        (icon.children + root.children).first { $0.role == kAXMenuRole }
    }

    /// The menu also has "Lock" and "Quit", so only an entry that names SSH may be pressed.
    /// "SSH" stays the same in every language.
    private func waitingEntry(below element: Element) -> Element? {
        element.children.lazy
            .filter { $0.role == kAXMenuRole }
            .flatMap(\.children)
            .first { $0.role == kAXMenuItemRole && $0.title.contains("SSH") }
    }

    /// Clicks the icon and puts the pointer back. Does nothing if another app hides the icon off screen.
    private func click(_ icon: Element) -> Bool {
        guard let frame = icon.frame else { return false }
        let point = CGPoint(x: frame.midX, y: frame.midY)
        var display = CGDirectDisplayID()
        var matches: UInt32 = 0
        guard CGGetDisplaysWithPoint(point, 1, &display, &matches) == .success, matches > 0,
            let original = CGEvent(source: nil)?.location
        else { return false }
        for type in [CGEventType.leftMouseDown, .leftMouseUp] {
            CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)?
                .post(tap: .cghidEventTap)
        }
        CGWarpMouseCursorPosition(original)
        return true
    }
}

private struct Element {
    let raw: AXUIElement

    init(_ raw: AXUIElement) { self.raw = raw }

    private func value(_ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(raw, name as CFString, &value) == .success ? value : nil
    }

    func element(_ name: String) -> Element? {
        guard let value = value(name), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return Element(value as! AXUIElement)
    }

    var children: [Element] { (value(kAXChildrenAttribute) as? [AXUIElement] ?? []).map(Element.init) }
    var role: String { value(kAXRoleAttribute) as? String ?? "" }
    var title: String { value(kAXTitleAttribute) as? String ?? "" }

    var frame: CGRect? {
        guard let value = value("AXFrame"), CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var frame = CGRect.zero
        return AXValueGetValue(value as! AXValue, .cgRect, &frame) ? frame : nil
    }

    func setTimeout(_ seconds: Float) { AXUIElementSetMessagingTimeout(raw, seconds) }

    @discardableResult func perform(_ action: String) -> AXError {
        AXUIElementPerformAction(raw, action as CFString)
    }

    /// `cannotComplete` means that the app was too busy to answer, usually because it reacted to the press.
    func press() -> Bool {
        let result = perform(kAXPressAction)
        return result == .success || result == .cannotComplete
    }
}
