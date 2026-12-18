import Foundation

/// The bundle id moved from app.android-manager to io.github.alexxbo.sdk-manager-for-android with the rename.
/// Window state lives in the defaults domain, so the first launch under the new id copies the old domain once.
public enum DefaultsMigration {
    public static let oldDomain = "app.android-manager"
    static let doneKey = "migratedFromAppAndroidManager"

    /// Values already set under the new id win: the user may have launched the new build before this ran.
    @discardableResult
    public static func run(oldDomain: [String: Any]?, into defaults: UserDefaults) -> Int {
        guard !defaults.bool(forKey: doneKey) else { return 0 }
        defaults.set(true, forKey: doneKey)
        var copied = 0
        for (key, value) in oldDomain ?? [:] where defaults.object(forKey: key) == nil {
            defaults.set(value, forKey: key)
            copied += 1
        }
        return copied
    }

    public static func runOnLaunch() {
        run(oldDomain: UserDefaults.standard.persistentDomain(forName: oldDomain), into: .standard)
    }
}
