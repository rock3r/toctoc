import AppKit
import Darwin

/// The process that probably asked for the SSH key.
///
/// 1Password does not report who asked. This is a best guess from the open connections to its
/// SSH agent, for display only. Do not use it for a security decision.
public struct Requester: Sendable, Equatable, Codable {
    /// The tool that asked, such as `git` or `ssh`.
    public let command: String
    /// The app or background program that started the tool.
    public let origin: String?
    public let originBundleURL: URL?
    public let workingDirectory: URL?
    public let processIdentifier: pid_t
    /// More than one process was connected. This is the one that started last.
    public let isAmbiguous: Bool

    public init(
        command: String, origin: String?, originBundleURL: URL?, workingDirectory: URL?,
        processIdentifier: pid_t, isAmbiguous: Bool
    ) {
        self.command = command
        self.origin = origin
        self.originBundleURL = originBundleURL
        self.workingDirectory = workingDirectory
        self.processIdentifier = processIdentifier
        self.isAmbiguous = isAmbiguous
    }
}

public struct RequesterFinder: Sendable {
    public init() {}

    /// Scans the current user's processes. Runs away from the caller's actor.
    @concurrent public func find() async -> Requester? {
        let clients = agentClients()
        guard let newest = clients.max(by: { $0.startTime < $1.startTime }) else { return nil }

        var ancestors: [ProcessDetails] = []
        var next = newest.parent
        while next > 1, ancestors.count < 32, let details = ProcessDetails(pid: next) {
            ancestors.append(details)
            next = details.parent
        }

        // `git push` starts `ssh`. The user knows the first one.
        let command = ancestors.first { $0.name == "git" }?.name ?? newest.name
        // The last app in the chain is the one on screen. The others are often helpers inside it.
        let app = ([newest] + ancestors).compactMap(\.outermostApp).last
        let shells: Set = ["zsh", "bash", "sh", "fish", "login", "git", "ssh", "env", "sudo"]
        let program = ancestors.last { !shells.contains($0.name) }?.name

        return Requester(
            command: command,
            origin: app?.deletingPathExtension().lastPathComponent ?? program,
            originBundleURL: app,
            workingDirectory: newest.workingDirectory,
            processIdentifier: newest.pid,
            isAmbiguous: clients.count > 1)
    }

    private func agentClients() -> [ProcessDetails] {
        var pids = [pid_t](repeating: 0, count: Int(proc_listallpids(nil, 0)) + 64)
        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        guard count > 0 else { return [] }
        let user = getuid()
        return pids.prefix(Int(count)).compactMap { pid in
            guard pid > 1, let details = ProcessDetails(pid: pid), details.user == user,
                details.isConnected(toSocketEndingIn: OnePassword.agentSocketSuffix)
            else { return nil }
            return details
        }
    }
}

private struct ProcessDetails {
    let pid: pid_t
    let parent: pid_t
    let user: uid_t
    let startTime: UInt64
    let name: String
    let path: String

    init?(pid: pid_t) {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { return nil }
        var buffer = [UInt8](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        self.pid = pid
        parent = pid_t(info.pbi_ppid)
        user = info.pbi_uid
        startTime = info.pbi_start_tvsec * 1_000_000 + info.pbi_start_tvusec
        path = length > 0 ? String(decoding: buffer.prefix(Int(length)), as: UTF8.self) : ""
        name = path.isEmpty ? "?" : (path as NSString).lastPathComponent
    }

    var outermostApp: URL? {
        let parts = path.split(separator: "/")
        guard let index = parts.firstIndex(where: { $0.hasSuffix(".app") }) else { return nil }
        return URL(filePath: "/" + parts[...index].joined(separator: "/"))
    }

    var workingDirectory: URL? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        let path = string(from: info.pvi_cdir.vip_path)
        return path.isEmpty ? nil : URL(filePath: path)
    }

    func isConnected(toSocketEndingIn suffix: String) -> Bool {
        let needed = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, nil, 0)
        guard needed > 0 else { return false }
        let stride = MemoryLayout<proc_fdinfo>.stride
        var descriptors = [proc_fdinfo](repeating: proc_fdinfo(), count: Int(needed) / stride + 8)
        let used = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, &descriptors, Int32(descriptors.count * stride))
        guard used > 0 else { return false }
        return descriptors.prefix(Int(used) / stride).contains { descriptor in
            guard descriptor.proc_fdtype == UInt32(PROX_FDTYPE_SOCKET) else { return false }
            var info = socket_fdinfo()
            let size = Int32(MemoryLayout<socket_fdinfo>.size)
            guard proc_pidfdinfo(pid, descriptor.proc_fd, PROC_PIDFDSOCKETINFO, &info, size) == size,
                info.psi.soi_family == AF_UNIX
            else { return false }
            // The client side holds the agent's address as its peer address.
            return string(from: info.psi.soi_proto.pri_un.unsi_caddr.ua_sun.sun_path).hasSuffix(suffix)
        }
    }
}

/// Reads a fixed-size C character array that may have no terminator.
private func string<T>(from tuple: T) -> String {
    withUnsafeBytes(of: tuple) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
}
