import Foundation

/// Something 1Password reported about an SSH approval that it did not show on screen.
public enum PromptEvent: Sendable, Equatable {
    /// 1Password hid the dialog and only marked its menu bar icon.
    case waiting(at: Date)
    /// Nobody answered in time, so 1Password refused the request.
    case timedOut(at: Date)
    /// The log cannot be read. The monitor keeps trying.
    case logUnavailable(LogProblem)
    /// The log can be read. Sent at the start and after a problem ends.
    case logAvailable
}

public enum LogProblem: Sendable, Equatable {
    case missing
    case accessDenied
    case other(code: Int32)
}

/// Facts about 1Password for Mac, checked against version 8.12.50.
public enum OnePassword {
    public static let bundleIdentifier = "com.1password.1password"

    /// How long 1Password waits before it refuses a request. Measured from its log.
    public static let promptLifetime: Duration = .seconds(60)

    /// Apple's certificate chain, plus the identifier and team of 1Password for Mac.
    static let codeRequirement = """
        anchor apple generic and identifier "com.1password.1password" \
        and certificate leaf[subject.OU] = "2BUA8C4S2C"
        """

    static let agentSocketSuffix = "2BUA8C4S2C.com.1password/t/agent.sock"

    public static var currentLogURL: URL {
        FileManager.default.homeDirectoryForCurrentUser.appending(
            path:
                "Library/Group Containers/2BUA8C4S2C.com.1password/Library/Application Support/1Password/Data/logs/1Password_rCURRENT.log"
        )
    }
}
