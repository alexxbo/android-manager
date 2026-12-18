import Foundation

private final class LineBuffer: @unchecked Sendable {
    private let lock = NSLock()
    private var pending = Data()
    private var all = Data()
    let onLine: @Sendable (String) -> Void

    init(onLine: @escaping @Sendable (String) -> Void) { self.onLine = onLine }

    /// The CLI redraws its progress bar with carriage returns, so both \r and \n end a line.
    func feed(_ data: Data) {
        lock.lock()
        all.append(data)
        pending.append(data)
        var lines: [String] = []
        while let i = pending.firstIndex(where: { $0 == 10 || $0 == 13 }) {
            let line = pending.subdata(in: pending.startIndex..<i)
            pending.removeSubrange(pending.startIndex...i)
            if !line.isEmpty { lines.append(String(decoding: line, as: UTF8.self)) }
        }
        lock.unlock()
        lines.forEach(onLine)
    }

    func flush() {
        lock.lock()
        let rest = pending
        pending = Data()
        lock.unlock()
        if !rest.isEmpty { onLine(String(decoding: rest, as: UTF8.self)) }
    }

    var text: String { lock.lock(); defer { lock.unlock() }; return String(decoding: all, as: UTF8.self) }
}

public struct CommandResult: Sendable {
    public let exitCode: Int32
    public let output: String
    public let cancelled: Bool
}

public enum Runner {
    /// Runs one process, streams each output line, and terminates it when the calling task is cancelled.
    @discardableResult
    public static func run(
        _ executable: String, _ args: [String],
        environment: [String: String]? = nil, cwd: URL? = nil,
        onLine: @escaping @Sendable (String) -> Void = { _ in }
    ) async -> CommandResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = args
        if let environment { process.environment = environment }
        if let cwd { process.currentDirectoryURL = cwd }
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        process.standardInput = FileHandle.nullDevice
        let buffer = LineBuffer(onLine: onLine)
        pipe.fileHandleForReading.readabilityHandler = { h in
            let d = h.availableData
            if !d.isEmpty { buffer.feed(d) }
        }
        let flag = CancelFlag()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { (cont: CheckedContinuation<CommandResult, Never>) in
                process.terminationHandler = { p in
                    pipe.fileHandleForReading.readabilityHandler = nil
                    let rest = pipe.fileHandleForReading.readDataToEndOfFile()
                    if !rest.isEmpty { buffer.feed(rest) }
                    buffer.flush()
                    cont.resume(returning: CommandResult(exitCode: p.terminationStatus, output: buffer.text, cancelled: flag.value))
                }
                do { try process.run() } catch {
                    pipe.fileHandleForReading.readabilityHandler = nil
                    cont.resume(returning: CommandResult(exitCode: 127, output: "Cannot start \(executable): \(error.localizedDescription)", cancelled: false))
                    return
                }
                if Task.isCancelled { flag.set(); process.terminate() }
            }
        } onCancel: {
            flag.set()
            if process.isRunning { process.terminate() }
        }
    }
}

final class CancelFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var v = false
    func set() { lock.lock(); v = true; lock.unlock() }
    var value: Bool { lock.lock(); defer { lock.unlock() }; return v }
}
