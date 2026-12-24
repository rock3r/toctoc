import AppKit
import OnePasswordPrompts

/// The two permissions that TocToc needs. macOS does not ask for them, so TocToc explains each one.
enum Permission {
    /// Read the 1Password log, to know that a request waits.
    case log
    /// Press "SSH request waiting" in the 1Password menu, to open the dialog.
    case control

    var title: String {
        switch self {
        case .log: "Let TocToc see waiting requests"
        case .control: "Let TocToc open the dialog"
        }
    }

    var steps: String {
        switch self {
        case .log:
            "In Files & Folders, open TocToc and turn on 1Password. TocToc only reads the 1Password log."
        case .control:
            if #available(macOS 27.3, *) {
                """
                In System & App Protection Override, click +, add TocToc and click Choose Apps. \
                Pick only 1Password and set it to Always. TocToc never answers the dialog.
                """
            } else {
                "In Accessibility, turn on TocToc. TocToc never answers the dialog."
            }
        }
    }

    @MainActor func openSettings() {
        // The request puts TocToc under Recently Requested, behind the + button.
        if self == .control { PromptRevealer.requestControl() }
        // Since macOS 27.3, Privacy_Accessibility is the name of System & App Protection Override.
        let pane = self == .log ? "Privacy_FilesAndFolders" : "Privacy_Accessibility"
        if let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }
}
