import Foundation

/// Follows the 1Password log and reports hidden SSH approvals.
///
/// Reading the log changes nothing in 1Password. The log format is not a public interface,
/// so a 1Password update can stop detection.
public struct PromptMonitor: Sendable {
    private let logURL: URL

    public init(logURL: URL = OnePassword.currentLogURL) {
        self.logURL = logURL
    }

    /// Events from now on, plus any request that is still waiting at the start.
    /// Ending the iteration stops the monitor.
    public func events() -> AsyncStream<PromptEvent> {
        AsyncStream { continuation in
            let follower = LogFollower(url: logURL) { continuation.yield($0) }
            continuation.onTermination = { _ in follower.stop() }
            follower.start()
        }
    }
}

/// All mutable state belongs to `queue`.
private final class LogFollower: @unchecked Sendable {
    private let url: URL
    private let emit: @Sendable (PromptEvent) -> Void
    private let queue = DispatchQueue(label: "OnePasswordPrompts.LogFollower", qos: .userInitiated)
    private let parser = LogParser()

    private var descriptor: Int32 = -1
    private var inode: ino_t = 0
    private var offset: off_t = 0
    private var partialLine = Data()
    private var fileEvents: (any DispatchSourceFileSystemObject)?
    private var timer: (any DispatchSourceTimer)?
    private var lastProblem: LogProblem?
    private var reportedAvailable = false
    private var hasOpenedOnce = false

    init(url: URL, emit: @escaping @Sendable (PromptEvent) -> Void) {
        self.url = url
        self.emit = emit
    }

    func start() {
        queue.async { [self] in
            check()
            // File events are the fast path. The timer finds a new log after a rotation or a 1Password start.
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.schedule(deadline: .now() + 2, repeating: 2, leeway: .milliseconds(500))
            timer.setEventHandler { [weak self] in self?.check() }
            timer.resume()
            self.timer = timer
        }
    }

    func stop() {
        queue.async { [self] in
            timer?.cancel()
            timer = nil
            closeFile()
        }
    }

    private func check() {
        var info = stat()
        if stat(url.path, &info) != 0 {
            let code = errno
            if descriptor >= 0 { readNewLines() }
            closeFile()
            report(problem(for: code))
            return
        }
        if descriptor >= 0, info.st_ino != inode {
            readNewLines()
            closeFile()
        }
        if descriptor < 0, !openFile() { return }
        readNewLines()
    }

    private func openFile() -> Bool {
        let fd = open(url.path, O_RDONLY | O_CLOEXEC)
        guard fd >= 0 else {
            report(problem(for: errno))
            return false
        }
        var info = stat()
        guard fstat(fd, &info) == 0 else {
            report(problem(for: errno))
            close(fd)
            return false
        }
        descriptor = fd
        inode = info.st_ino
        partialLine.removeAll()
        lastProblem = nil
        if !reportedAvailable {
            reportedAvailable = true
            emit(.logAvailable)
        }

        if hasOpenedOnce {
            offset = 0
        } else {
            hasOpenedOnce = true
            offset = info.st_size
            reportStillWaiting(size: info.st_size)
        }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd, eventMask: [.write, .extend, .rename, .delete], queue: queue)
        source.setEventHandler { [weak self] in self?.check() }
        source.setCancelHandler { close(fd) }
        source.resume()
        fileEvents = source
        return true
    }

    private func closeFile() {
        fileEvents?.cancel()
        fileEvents = nil
        descriptor = -1
        inode = 0
        offset = 0
        partialLine.removeAll()
    }

    /// Finds requests from the last minute that have no matching time-out yet.
    private func reportStillWaiting(size: off_t) {
        let length = min(size, 128 * 1024)
        let text = String(decoding: read(from: size - length, count: Int(length)), as: UTF8.self)
        let oldest = Date.now.addingTimeInterval(-Double(OnePassword.promptLifetime.components.seconds))
        var open: [Date] = []
        for line in text.split(separator: "\n") {
            switch parser.event(in: line) {
            case .waiting(let date): open.append(date)
            case .timedOut: if !open.isEmpty { open.removeFirst() }
            default: break
            }
        }
        for date in open where date > oldest { emit(.waiting(at: date)) }
    }

    private func readNewLines() {
        var info = stat()
        guard descriptor >= 0, fstat(descriptor, &info) == 0 else { return }
        if info.st_size < offset {
            offset = 0
            partialLine.removeAll()
        }
        while offset < info.st_size {
            let chunk = read(from: offset, count: Int(min(info.st_size - offset, 256 * 1024)))
            if chunk.isEmpty { break }
            offset += off_t(chunk.count)
            partialLine.append(chunk)
        }
        guard let end = partialLine.lastIndex(of: UInt8(ascii: "\n")) else { return }
        let text = String(decoding: partialLine[...end], as: UTF8.self)
        partialLine = Data(partialLine[(end + 1)...])
        for line in text.split(separator: "\n") {
            if let event = parser.event(in: line) { emit(event) }
        }
    }

    private func read(from start: off_t, count: Int) -> Data {
        guard count > 0 else { return Data() }
        var data = Data(count: count)
        let received = data.withUnsafeMutableBytes { pread(descriptor, $0.baseAddress, count, start) }
        return received > 0 ? data.prefix(received) : Data()
    }

    private func problem(for code: Int32) -> LogProblem {
        switch code {
        case ENOENT, ENOTDIR: .missing
        case EPERM, EACCES: .accessDenied
        default: .other(code: code)
        }
    }

    private func report(_ problem: LogProblem) {
        reportedAvailable = false
        guard problem != lastProblem else { return }
        lastProblem = problem
        emit(.logUnavailable(problem))
    }
}
