import Foundation

/// Every path the app touches, in one value, so tests can point all of it at a scratch home.
public struct AMEnvironment: Sendable {
    public var home: String
    public var sdk: URL
    public var androidBinary: String
    /// Nil until the user picks a folder. No folder fits everyone, and a scan of a folder that holds none of the
    /// user's projects marks every package they use as "not found in projects".
    public var projectsRoot: URL?
    public var supportDir: URL

    public var avdHome: URL { URL(fileURLWithPath: home).appendingPathComponent(".android/avd") }
    public var qemuImg: URL { sdk.appendingPathComponent("emulator/qemu-img") }

    /// Android Studio creates new projects in ~/AndroidStudioProjects, so before a folder is chosen the picker opens there.
    public var projectsPickerStart: URL {
        if let projectsRoot { return projectsRoot }
        let studio = URL(fileURLWithPath: home).appendingPathComponent("AndroidStudioProjects")
        var isDir: ObjCBool = false
        return FileManager.default.fileExists(atPath: studio.path, isDirectory: &isDir) && isDir.boolValue ? studio : URL(fileURLWithPath: home)
    }

    public init(home: String, sdk: URL, androidBinary: String, projectsRoot: URL?, supportDir: URL) {
        self.home = home
        self.sdk = sdk
        self.androidBinary = androidBinary
        self.projectsRoot = projectsRoot
        self.supportDir = supportDir
    }

    /// HOME comes from the environment so a scratch home redirects the CLI and the AVD home together:
    /// the CLI ignores ANDROID_AVD_HOME and always reads $HOME/.android/avd.
    public static func current(environment env: [String: String] = ProcessInfo.processInfo.environment) -> AMEnvironment {
        let home = env["HOME"] ?? NSHomeDirectory()
        let h = URL(fileURLWithPath: home)
        let saved = SavedSettings.load(supportDir: h.appendingPathComponent("Library/Application Support/AndroidManager"))
        return AMEnvironment(
            home: home,
            sdk: URL(fileURLWithPath: saved.sdkPath ?? h.appendingPathComponent("Library/Android/sdk").path),
            androidBinary: findAndroidBinary(environment: env),
            projectsRoot: saved.projectsRoot.map { URL(fileURLWithPath: $0) },
            supportDir: h.appendingPathComponent("Library/Application Support/AndroidManager"))
    }

    /// AM_ANDROID_BINARY replaces the lookup, so a run can show the missing-CLI state without touching the real install.
    public static func findAndroidBinary(environment: [String: String] = ProcessInfo.processInfo.environment) -> String {
        if let o = environment["AM_ANDROID_BINARY"], !o.isEmpty { return o }
        for p in ["/opt/homebrew/bin/android", "/usr/local/bin/android"] where FileManager.default.isExecutableFile(atPath: p) {
            return p
        }
        return "/opt/homebrew/bin/android"
    }

    /// The child's environment: the parent's with HOME pinned.
    public var childEnvironment: [String: String] {
        var e = ProcessInfo.processInfo.environment
        e["HOME"] = home
        return e
    }

    public func androidArgs(_ args: [String]) -> [String] { ["--no-metrics", "--sdk=\(sdk.path)"] + args }
}

public struct SavedSettings: Codable, Sendable {
    public var sdkPath: String?
    public var projectsRoot: String?

    static func file(_ dir: URL) -> URL { dir.appendingPathComponent("settings.json") }

    public static func load(supportDir: URL) -> SavedSettings {
        guard let d = try? Data(contentsOf: file(supportDir)),
              let s = try? JSONDecoder().decode(SavedSettings.self, from: d) else { return SavedSettings() }
        return s
    }

    public func save(supportDir: URL) throws {
        try FileManager.default.createDirectory(at: supportDir, withIntermediateDirectories: true)
        try JSONEncoder().encode(self).write(to: Self.file(supportDir), options: .atomic)
    }
}
