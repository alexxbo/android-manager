import Foundation

public enum ChangeKind: String, Sendable { case install, remove, update }

public struct PlannedChange: Identifiable, Hashable, Sendable {
    public var id: String { kind.rawValue + ":" + entry.id }
    public let kind: ChangeKind
    public let entry: CatalogEntry

    public init(kind: ChangeKind, entry: CatalogEntry) { self.kind = kind; self.entry = entry }

    /// Bytes freed for a removal; an install's download size is not part of the CLI's listing, so it is nil.
    public var knownSize: Int64? { kind == .install ? nil : entry.installed?.sizeBytes }

    public func arguments() -> [String] {
        switch kind {
        case .install: return ["sdk", "install"] + (entry.channel.installFlag.map { [$0] } ?? []) + [entry.installSpec]
        case .remove: return ["sdk", "remove", entry.path]
        case .update: return ["sdk", "update", entry.path]
        }
    }
}

public enum ChangeOutcome: Sendable, Equatable {
    case done, failed(String), cancelled
}

public enum ChangeRunner {
    /// The CLI exits 0 even for an unknown package ("Package X not found." / "No url for X. Ignoring."),
    /// so those lines are failures.
    public static func judge(_ r: CommandResult) -> ChangeOutcome {
        if r.cancelled { return .cancelled }
        if r.exitCode != 0 { return .failed("Exit code \(r.exitCode)") }
        let markers = ["not found", "No url for"]
        if let line = r.output.split(whereSeparator: \.isNewline).first(where: { l in markers.contains { l.contains($0) } }) { return .failed(String(line)) }
        return .done
    }

    /// One change at a time, in order; stops at the first failure or cancel.
    public static func run(_ changes: [PlannedChange], env: AMEnvironment,
                           onStart: @escaping @Sendable (PlannedChange) -> Void = { _ in },
                           onLine: @escaping @Sendable (String) -> Void) async -> [(PlannedChange, ChangeOutcome)] {
        var results: [(PlannedChange, ChangeOutcome)] = []
        for c in changes {
            if Task.isCancelled { results.append((c, .cancelled)); break }
            onStart(c)
            let r = await Runner.run(env.androidBinary, env.androidArgs(c.arguments()), environment: env.childEnvironment, onLine: onLine)
            let o = judge(r)
            results.append((c, o))
            if o != .done { break }
        }
        return results
    }
}
