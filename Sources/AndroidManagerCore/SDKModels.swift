import Foundation

public enum Channel: Int, Comparable, Codable, Sendable, CaseIterable {
    case stable = 0, beta, canary
    public static func < (a: Channel, b: Channel) -> Bool { a.rawValue < b.rawValue }
    public var title: String { ["Stable", "Beta", "Canary"][rawValue] }

    /// The CLI hides preview packages unless asked; the flag it needs is the channel's.
    public var installFlag: String? { self == .beta ? "--beta" : self == .canary ? "--canary" : nil }

    public static func classify(path: String, version: String) -> Channel {
        if path.lowercased().contains("canary") { return .canary }
        let preview = ["-alpha", "-beta", "-rc", "-dev"]
        if preview.contains(where: { version.contains($0) || path.contains($0) }) { return .beta }
        return .stable
    }
}

/// One row of `android sdk list` output. `path` uses the CLI's slash form.
public struct ListedPackage: Hashable, Sendable {
    public let path: String
    public let version: String
    public let description: String
    public var channel: Channel { Channel.classify(path: path, version: version) }

    public init(path: String, version: String, description: String) { self.path = path; self.version = version; self.description = description }
}

public struct InstalledPackage: Hashable, Sendable, Codable {
    public let path: String
    public let displayName: String
    public let version: String
    public let obsolete: Bool
    public let directory: String
    public var sizeBytes: Int64

    public init(path: String, displayName: String, version: String, obsolete: Bool, directory: String, sizeBytes: Int64) {
        self.path = path; self.displayName = displayName; self.version = version; self.obsolete = obsolete
        self.directory = directory; self.sizeBytes = sizeBytes
    }
}

public enum VersionOrder {
    /// Numeric dotted comparison; a preview ("-rc.1") sorts below its release.
    public static func compare(_ a: String, _ b: String) -> ComparisonResult {
        func split(_ s: String) -> ([Int], Bool) {
            let parts = s.split(separator: "-", maxSplits: 1)
            let nums = (parts.first ?? "").split(separator: ".").map { Int($0) ?? 0 }
            return (nums, parts.count > 1)
        }
        let (x, xp) = split(a), (y, yp) = split(b)
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0, r = i < y.count ? y[i] : 0
            if l != r { return l < r ? .orderedAscending : .orderedDescending }
        }
        if xp != yp { return xp ? .orderedAscending : .orderedDescending }
        return .orderedSame
    }
}

public enum SDKListParser {
    public struct Result: Sendable {
        public var installed: [ListedPackage] = []
        public var available: [ListedPackage] = []
    }

    /// Format (CLI 1.1): "Installed packages:" / "Available packages:" headers, then rows indented by two spaces
    /// with path, version and description separated by runs of two or more spaces.
    public static func parse(_ text: String) -> Result {
        var result = Result()
        var section = 0
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = String(raw)
            if line.hasPrefix("Installed packages") { section = 1; continue }
            if line.hasPrefix("Available packages") { section = 2; continue }
            guard section != 0, line.hasPrefix("  "), let pkg = row(line) else { continue }
            if section == 1 { result.installed.append(pkg) } else { result.available.append(pkg) }
        }
        return result
    }

    static func row(_ line: String) -> ListedPackage? {
        var rest = Substring(line.trimmingCharacters(in: .whitespaces))
        guard let path = take(&rest), let version = take(&rest) else { return nil }
        let desc = rest.trimmingCharacters(in: .whitespaces)
        return ListedPackage(path: path, version: version, description: desc)
    }

    private static func take(_ s: inout Substring) -> String? {
        guard !s.isEmpty else { return nil }
        var i = s.startIndex
        while i < s.endIndex {
            if s[i] == " ", s.index(after: i) < s.endIndex, s[s.index(after: i)] == " " { break }
            i = s.index(after: i)
        }
        let token = String(s[s.startIndex..<i])
        s = Substring(s[i...].drop(while: { $0 == " " }))
        return token.isEmpty ? nil : token
    }
}

public enum PackageXMLParser {
    public struct Parsed: Sendable {
        public var path = "", displayName = "", version = ""
        public var obsolete = false
    }

    /// The system-image file carries a second major/minor/micro inside a dependency, so only the
    /// numbers directly under <revision> count.
    public static func parse(_ data: Data) -> Parsed? {
        let d = Delegate()
        let p = XMLParser(data: data)
        p.delegate = d
        guard p.parse(), !d.out.path.isEmpty else { return nil }
        var o = d.out
        let m = d.num["major"] ?? "0", n = d.num["minor"] ?? "0", u = d.num["micro"] ?? "0"
        o.version = "\(m).\(n).\(u)" + (d.num["preview"].map { "-rc.\($0)" } ?? "")
        return o
    }

    private final class Delegate: NSObject, XMLParserDelegate {
        var out = Parsed()
        var num: [String: String] = [:]
        var stack: [String] = []
        var text = ""
        var seenRevision = false

        func parser(_ p: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
            stack.append(name)
            text = ""
            if name == "localPackage" {
                out.path = (attributes["path"] ?? "").replacingOccurrences(of: ";", with: "/")
                out.obsolete = attributes["obsolete"] == "true"
            }
        }

        func parser(_ p: XMLParser, foundCharacters s: String) { text += s }

        func parser(_ p: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
            defer { stack.removeLast(); text = "" }
            let parent = stack.count >= 2 ? stack[stack.count - 2] : ""
            let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if name == "display-name", out.displayName.isEmpty { out.displayName = t }
            if parent == "revision", stack.count >= 3, stack[stack.count - 3] == "localPackage",
               ["major", "minor", "micro", "preview"].contains(name) { num[name] = t }
        }
    }
}

public enum SDKScanner {
    /// Walks the SDK for package.xml files. A package directory is never descended into, which also
    /// skips the thousands of nested files inside system images and NDKs.
    public static func installed(sdk: URL, withSizes: Bool = true) -> [InstalledPackage] {
        var out: [InstalledPackage] = []
        func walk(_ dir: URL, depth: Int) {
            let fm = FileManager.default
            let xml = dir.appendingPathComponent("package.xml")
            if let data = try? Data(contentsOf: xml), let p = PackageXMLParser.parse(data) {
                out.append(InstalledPackage(
                    path: p.path, displayName: p.displayName, version: p.version, obsolete: p.obsolete,
                    directory: dir.path, sizeBytes: withSizes ? DiskSize.allocated(dir) : 0))
                return
            }
            guard depth < 6, let kids = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) else { return }
            for k in kids where (try? k.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true { walk(k, depth: depth + 1) }
        }
        walk(sdk, depth: 0)
        return out.sorted { $0.path < $1.path }
    }
}

public enum AMFormat {
    /// The UI is English only, whatever the system language is.
    public static func date(_ d: Date) -> String {
        d.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(Locale(identifier: "en_US")))
    }
}

public enum DiskSize {
    /// Allocated bytes, the number Finder's "size on disk" shows; symlinks are counted, never followed.
    public static func allocated(_ url: URL) -> Int64 {
        let fm = FileManager.default
        var total: Int64 = 0
        let keys: Set<URLResourceKey> = [.totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
        func size(_ u: URL) -> Int64 {
            guard let v = try? u.resourceValues(forKeys: keys) else { return 0 }
            return Int64(v.totalFileAllocatedSize ?? v.fileAllocatedSize ?? 0)
        }
        total += size(url)
        guard let e = fm.enumerator(at: url, includingPropertiesForKeys: Array(keys), options: []) else { return total }
        for case let u as URL in e { total += size(u) }
        return total
    }

    /// Decimal units like Finder, always with a dot, since the UI is English only.
    public static func format(_ bytes: Int64) -> String {
        let b = Double(bytes)
        if b >= 1e12 { return String(format: "%.2f TB", b / 1e12) }
        if b >= 1e9 { return String(format: "%.2f GB", b / 1e9) }
        if b >= 1e6 { return String(format: "%.1f MB", b / 1e6) }
        if b >= 1e3 { return String(format: "%.0f KB", b / 1e3) }
        return "\(bytes) bytes"
    }
}
