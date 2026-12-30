import AppKit
import OnePasswordPrompts

/// Asks 1Password to sign a few random bytes, to cause a real approval.
///
/// 1Password remembers an approval for as long as the app that asked is open. So the request comes
/// from a second, short-lived copy of TocToc. If TocToc asked itself, only the first test would work.
enum TestRequest {
    enum Problem: String, Error {
        case noAgent, noKeys, cannotPrepare, refused, noAnswer

        var message: String {
            switch self {
            case .noAgent:
                "TocToc cannot reach the 1Password SSH agent. Open 1Password, and check that the agent is on."
            case .noKeys: "The 1Password SSH agent is on, but it offers no SSH keys."
            case .cannotPrepare: "TocToc could not prepare the test."
            case .refused: "The test request was refused, or it expired."
            case .noAnswer: "The test did not finish."
            }
        }
    }

    private static let argument = "--send-test-request"

    // MARK: In TocToc

    @MainActor static func run() async -> Result<Void, Problem> {
        let output = FileManager.default.temporaryDirectory.appending(path: "toctoc-test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: output) }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        configuration.activates = false
        configuration.addsToRecentItems = false
        configuration.arguments = [argument, output.path(percentEncoded: false)]
        guard
            (try? await NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration))
                != nil
        else { return .failure(.cannotPrepare) }

        // A request lives for one minute.
        let deadline = ContinuousClock.now + .seconds(75)
        while ContinuousClock.now < deadline {
            if let text = try? String(contentsOf: output, encoding: .utf8) {
                return Problem(rawValue: text).map { .failure($0) } ?? .success(())
            }
            try? await Task.sleep(for: .milliseconds(200))
        }
        return .failure(.noAnswer)
    }

    // MARK: In the second copy

    static var outputForThisProcess: URL? {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: argument), index + 1 < arguments.count else { return nil }
        return URL(filePath: arguments[index + 1])
    }

    @MainActor static func runAndExit(writingTo output: URL) {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        Task {
            let problem = await sign()
            try? Data((problem?.rawValue ?? "approved").utf8).write(to: output, options: .atomic)
            exit(0)
        }
        app.run()
    }

    @concurrent private static func sign() async -> Problem? {
        let socket =
            OnePassword.currentLogURL.path(percentEncoded: false)
            .components(separatedBy: "/Library/Application Support/")[0] + "/t/agent.sock"
        let list = sshAdd(["-L"], socket: socket)
        // 1 means that the agent answered and has no keys. 2 means that no agent answered.
        guard list.status == 0 || list.status == 1 else { return .noAgent }
        guard list.status == 0, let key = list.output.split(separator: "\n").first else { return .noKeys }
        let file = FileManager.default.temporaryDirectory.appending(path: "toctoc-test-\(UUID().uuidString).pub")
        guard (try? Data("\(key)\n".utf8).write(to: file)) != nil else { return .cannotPrepare }
        defer { try? FileManager.default.removeItem(at: file) }
        return sshAdd(["-T", file.path(percentEncoded: false)], socket: socket).status == 0 ? nil : .refused
    }

    private static func sshAdd(_ arguments: [String], socket: String) -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/ssh-add")
        process.arguments = arguments
        process.environment = ["SSH_AUTH_SOCK": socket]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return (-1, "") }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }
}
